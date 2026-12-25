module PatientPortal
  class ObservationReviewsController < BaseController
    before_action { require_clinic_permission(:observations) }

    def create
      patient = Patient.where(account: clinic_account).find(params[:patient_id])
      observation = patient.patient_observations.current.find(params[:observation_id])
      review = ObservationReview.new(account: clinic_account, patient: patient, patient_observation: observation,
        reviewer: current_user, status: params[:status], notes: params[:notes])
      if review.save
        redirect_to patient_observations_path(patient_id: patient.id), notice: "Review recorded.", status: :see_other
      else
        redirect_to patient_observations_path(patient_id: patient.id), alert: review.errors.full_messages.join(". "), status: :see_other
      end
    end
  end
end
