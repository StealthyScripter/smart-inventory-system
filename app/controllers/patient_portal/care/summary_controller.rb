module PatientPortal
  module Care
    class SummaryController < BaseController
      def index
        @latest_measurements = care_patient.patient_observations.current.calculable
          .where(id: ClinicalRelease.released.where(patient: care_patient, record_type: "PatientObservation").select(:record_id))
          .where(id: ObservationReview.latest.where(status: "verified").select(:patient_observation_id)).order(observed_at: :desc, id: :desc).to_a.group_by(&:measurement_type).transform_values(&:first)
        @appointments = care_patient.appointments.order(starts_at: :desc).limit(25)
      end
    end
  end
end
