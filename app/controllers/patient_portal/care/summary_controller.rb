module PatientPortal
  module Care
    class SummaryController < BaseController
      def index
        released_measurements = care_patient.patient_observations.current.calculable
          .where(id: ClinicalRelease.released.where(patient: care_patient, record_type: "PatientObservation").select(:record_id))
          .where(id: ObservationReview.latest.where(status: "verified").select(:patient_observation_id))
        @shared_measurement_count = released_measurements.count
        @latest_measurements = released_measurements.order(observed_at: :desc, id: :desc).to_a.group_by(&:measurement_type).transform_values(&:first)
        upcoming = care_patient.appointments.where(starts_at: Time.current..).where.not(status: %w[completed cancelled no_show])
        @upcoming_count = upcoming.count
        @appointments = upcoming.order(:starts_at).limit(25)
        @medication_count = care_patient.medication_records.count(&:released_to_patient?)
      end
    end
  end
end
