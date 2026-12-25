module PatientPortal
  class ClinicalReleasesController < BaseController
    before_action { require_clinic_permission(:releases) }

    def create
      patient = Patient.where(account: clinic_account).find(params[:patient_id])
      scope = case params[:record_type]
      when "PatientObservation" then patient.patient_observations.current
      when "Consultation" then patient.consultations.current
      when "TreatmentPlan" then patient.treatment_plans
      when "MedicationRecord" then patient.medication_records
      else return head :unprocessable_content
      end
      record = scope.find(params[:record_id])
      release = ClinicalRelease.new(account: clinic_account, patient: patient, record: record, actor: current_user,
        decision: params[:decision], reason: params[:reason])
      if release.save
        redirect_to patient_patient_path(patient), notice: "Patient visibility recorded.", status: :see_other
      else
        redirect_to patient_patient_path(patient), alert: release.errors.full_messages.join(". "), status: :see_other
      end
    end
  end
end
