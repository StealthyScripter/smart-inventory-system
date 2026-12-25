require "csv"
module PatientPortal
  module Care
    class ObservationsController < BaseController
      def index
        @history = released_observations.or(own_observations).distinct.order(observed_at: :desc, id: :desc)
        @history = @history.where(measurement_type: params[:measurement_type]) if params[:measurement_type].present?
        @history = @history.where(observed_at: Date.iso8601(params[:from]).beginning_of_day..) if params[:from].present?
        @history = @history.where(observed_at: ..Date.iso8601(params[:to]).end_of_day) if params[:to].present?
        if request.format.csv?
          content = CSV.generate do |csv|
            csv << %w[id measurement original_value original_unit normalized_value normalized_unit observed_at source verification previous_id]
            @history.each do |r|
              csv << [r.id, r.measurement_type, r.value, r.unit, r.normalized_value, r.normalized_unit, r.observed_at.iso8601, r.patient_reported? ? "patient-reported" : "clinical", r.verification_status, r.previous_id].map { |v| v.to_s.match?(/\A[=+@\-\t\r\n]/) ? "'#{v}" : v }
            end
          end
          return send_data content, type: "text/csv", filename: "my-measurements.csv"
        end
        @trend = PatientTrend.series(@history.current)
        @history = @history.offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
      rescue Date::Error
        redirect_to patient_care_observations_path, alert: "Enter valid filter dates."
      end

      def new
        @observation = care_patient.patient_observations.new(observed_at: Time.current.change(sec: 0))
        if params[:previous_id].present?
          previous = own_observations.current.find(params[:previous_id])
          @observation.assign_attributes(previous.attributes.slice("measurement_type", "value", "unit", "observed_at"))
          @observation.previous = previous
        end
      end

      def create
        data = params.require(:patient_observation).permit(:measurement_type, :value, :unit, :observed_at, :notes, :previous_id, :correction_reason, :medication_record_id)
        data[:medication_record_id] = care_patient.medication_records.select(&:released_to_patient?).find { |r| r.id.to_s == data[:medication_record_id] }&.id || (raise ActiveRecord::RecordNotFound) if data[:medication_record_id].present?
        previous = own_observations.current.find(data.delete(:previous_id)) if data[:previous_id].present?
        @observation = care_patient.patient_observations.new(data.merge(account: care_access.account, recorder: current_user,
          previous: previous, source: "patient-reported", patient_reported: true))
        if @observation.save
          redirect_to patient_care_observations_path, notice: "Information submitted for clinical review.", status: :see_other
        else
          render :new, status: :unprocessable_content
        end
      rescue ActiveRecord::RecordNotUnique
        redirect_to patient_care_observations_path, alert: "That record was already corrected.", status: :see_other
      end

      private

      def own_observations
        care_patient.patient_observations.where(patient_reported: true, recorder: current_user)
      end

      def released_observations
        care_patient.patient_observations.where(id: ClinicalRelease.released.where(patient: care_patient, record_type: "PatientObservation").select(:record_id))
          .where(id: ObservationReview.latest.where(status: "verified").select(:patient_observation_id))
      end
    end
  end
end
