# Migration helper shared by later clinical schema changes; never mutates historical data.
module ClinicHistoryProtection
  TABLES = %w[patient_observations consultations patient_intakes observation_reviews clinical_releases clinical_revisions treatment_feedbacks patient_financial_entries].freeze

  def self.install(connection)
    return unless connection.table_exists?(:patient_observations) && connection.column_exists?(:patient_observations, :original_value)
    if connection.adapter_name == "PostgreSQL"
      connection.execute <<~SQL
        CREATE OR REPLACE FUNCTION clinic_reject_history_change() RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN RAISE EXCEPTION 'Clinical and financial history is append-only'; RETURN OLD; END; $$
      SQL
    end
    TABLES.select { |table| connection.table_exists?(table) }.each do |table|
      %w[UPDATE DELETE].each do |operation|
        name = "protect_#{table}_#{operation.downcase}"
        if connection.adapter_name == "PostgreSQL"
          connection.execute "DROP TRIGGER IF EXISTS #{name} ON #{table}"
          connection.execute "CREATE TRIGGER #{name} BEFORE #{operation} ON #{table} FOR EACH ROW EXECUTE FUNCTION clinic_reject_history_change()"
        else
          connection.execute "DROP TRIGGER IF EXISTS #{name}"
          connection.execute "CREATE TRIGGER #{name} BEFORE #{operation} ON #{table} BEGIN SELECT RAISE(ABORT, 'Clinical and financial history is append-only'); END"
        end
      end
    end
    install_observation_actor(connection) if connection.table_exists?(:patient_observations)
  end

  def self.install_observation_actor(connection)
    staff = "EXISTS (SELECT 1 FROM clinic_memberships cm JOIN accounts a ON a.id = cm.account_id WHERE cm.account_id = NEW.account_id AND cm.user_id = NEW.recorder_id AND cm.active = TRUE AND a.status = 'active')"
    patient = "EXISTS (SELECT 1 FROM patient_accesses pa JOIN accounts a ON a.id = pa.account_id WHERE pa.account_id = NEW.account_id AND pa.patient_id = NEW.patient_id AND pa.user_id = NEW.recorder_id AND pa.active = TRUE AND a.status = 'active')"
    if connection.adapter_name == "PostgreSQL"
      connection.execute <<~SQL
        CREATE OR REPLACE FUNCTION clinic_check_observation_actor() RETURNS trigger LANGUAGE plpgsql AS $$
        BEGIN
          IF (NEW.patient_reported AND NOT #{patient}) OR (NOT NEW.patient_reported AND NOT #{staff}) THEN
            RAISE EXCEPTION 'Observation actor is not authorized for this patient organization';
          END IF;
          RETURN NEW;
        END; $$
      SQL
      connection.execute "DROP TRIGGER IF EXISTS check_observation_actor ON patient_observations"
      connection.execute "CREATE TRIGGER check_observation_actor BEFORE INSERT ON patient_observations FOR EACH ROW EXECUTE FUNCTION clinic_check_observation_actor()"
    else
      connection.execute "DROP TRIGGER IF EXISTS check_observation_actor"
      connection.execute <<~SQL
        CREATE TRIGGER check_observation_actor BEFORE INSERT ON patient_observations
        WHEN (NEW.patient_reported = 1 AND NOT #{patient}) OR (NEW.patient_reported = 0 AND NOT #{staff})
        BEGIN SELECT RAISE(ABORT, 'Observation actor is not authorized for this patient organization'); END
      SQL
    end
  end
end
