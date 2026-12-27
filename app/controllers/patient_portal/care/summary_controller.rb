module PatientPortal
  module Care
    class SummaryController < BaseController
      def notifications
        index
      end

      def index
        released_measurements = care_patient.patient_observations.current.calculable
          .where(id: ClinicalRelease.released.where(patient: care_patient, record_type: "PatientObservation").select(:record_id))
          .where(id: ObservationReview.latest.where(status: "verified").select(:patient_observation_id))
        @latest_measurements = released_measurements.order(observed_at: :desc, id: :desc).to_a.group_by(&:measurement_type).transform_values(&:first)
        upcoming = care_patient.appointments.where(starts_at: Time.current..).where.not(status: %w[completed cancelled no_show])
        @appointments = upcoming.order(:starts_at).limit(25)
      end
    end
  end
end
