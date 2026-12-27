require "csv"

module PatientPortal
  class ObservationsController < BaseController
    before_action do
      head :forbidden unless clinic_can?(:observations) || clinic_can?(:vital_signs)
    end
    before_action :select_patient

    def index
      return unless @patient
      @history = visible_observations.includes(:recorder, :previous, :correction).order(observed_at: :desc, id: :desc)
      @history = @history.where(measurement_type: params[:measurement_type]) if params[:measurement_type].present?
      @history = @history.where(observed_at: parse_date(:from).beginning_of_day..) if params[:from].present?
      @history = @history.where(observed_at: ..parse_date(:to).end_of_day) if params[:to].present?
      if params[:format] == "csv"
        csv = CSV.generate do |out|
          out << %w[patient_identifier observation_id measurement_type value unit observed_at recorded_by source notes previous_id correction_reason recorded_at normalized_value normalized_unit normalization_method verification_status reference_interval collection_context specimen_type device_method consultation_id appointment_id]
          @history.find_each do |r|
            out << [@patient.identifier, r.id, r.measurement_type, r.value, r.unit, r.observed_at.iso8601,
              r.recorder.full_name, r.source, r.notes, r.previous_id, r.correction_reason, r.created_at.iso8601, r.normalized_value, r.normalized_unit, r.normalization_method, r.verification_status, r.reference_interval, r.collection_context, r.specimen_type, r.device_method, r.consultation_id, r.appointment_id].map { |v| csv_cell(v) }
          end
        end
        return send_data csv, filename: "patient-#{@patient.id}-history.csv", type: "text/csv"
      end
      @latest = visible_observations.current.order(observed_at: :desc, id: :desc).to_a.group_by(&:measurement_type)
      @calculations = PatientSummary.new(@patient, measurement_types: allowed_measurements).calculations
      @trend = PatientTrend.series(@history.current.calculable)
      @statistics = PatientSummary.new(@patient, measurement_types: allowed_measurements)
      @history = @history.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    rescue Date::Error
      redirect_to patient_observations_path(patient_id: @patient.id), alert: "Enter valid filter dates."
    end

    def new
      return redirect_to patient_observations_path unless @patient
      return redirect_to patient_chart_path(@patient, section: "flowsheets", record: "1"), status: :see_other unless params[:previous_id].present?
      @observation = @patient.patient_observations.new(observed_at: Time.current.change(sec: 0), source: "clinic")
      if params[:previous_id].present?
        original = visible_observations.current.find(params[:previous_id])
        @observation.assign_attributes(original.attributes.slice("measurement_type", "value", "unit", "observed_at", "source", "notes", "reference_interval", "collection_context"))
        @observation.previous = original
      end
    end

    def create
      return head :unprocessable_content unless @patient
      data = params.require(:patient_observation).permit(:measurement_type, :value, :unit, :observed_at, :source, :notes, :previous_id, :correction_reason, :reference_interval, :collection_context, :specimen_type, :device_method, :consultation_id, :appointment_id, :medication_record_id)
      return head :forbidden unless allowed_measurements.include?(data[:measurement_type])
      previous = visible_observations.current.find(data.delete(:previous_id)) if data[:previous_id].present?
      if previous && !clinic_can?(:observations) && (previous.recorder_id != current_user.id || previous.verification_status == "verified")
        return head :forbidden
      end
      data[:medication_record_id] = @patient.medication_records.find(data[:medication_record_id]).id if data[:medication_record_id].present?
      data[:consultation_id] = @patient.consultations.find(data[:consultation_id]).id if data[:consultation_id].present?
      data[:appointment_id] = @patient.appointments.find(data[:appointment_id]).id if data[:appointment_id].present?
      @observation = @patient.patient_observations.new(data.merge(account: workspace_account, recorder: current_user, previous: previous))
      if @observation.save
        redirect_to patient_observations_path(patient_id: @patient.id), notice: "Observation recorded.", status: :see_other
      else
        render :new, status: :unprocessable_content
      end
    rescue ActiveRecord::RecordNotUnique
      @observation.errors.add(:base, "This observation was already corrected. Reload history.")
      render :new, status: :conflict
    end

    private

    def allowed_measurements
      clinic_can?(:observations) ? PatientMeasurements.types : PatientMeasurements::VITAL_TYPES
    end

    def visible_observations
      @patient.patient_observations.where(measurement_type: allowed_measurements)
    end

    def select_patient
      @patients = Patient.where(account: workspace_account).order(:name)
      @patient = @patients.find(params[:patient_id]) if params[:patient_id].present?
    end

    def parse_date(key)
      Date.iso8601(params[key])
    end

    def csv_cell(value)
      text = value.to_s
      # Prevent spreadsheet formula execution in free-text exports.
      text.match?(/\A[=+@\-\t\r\n]/) ? "'#{text}" : text
    end
  end
end
