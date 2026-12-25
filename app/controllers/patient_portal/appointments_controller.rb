module PatientPortal
  class AppointmentsController < RecordsController
    before_action -> { require_clinic_permission(:appointments) }

    def index
      scope = records.includes(:patient, :physician)
      scope = scope.where(starts_at: Date.iso8601(params[:from]).beginning_of_day..) if params[:from].present?
      scope = scope.where(starts_at: ..Date.iso8601(params[:to]).end_of_day) if params[:to].present?
      scope = scope.where(physician_id: params[:physician_id]) if params[:physician_id].present?
      scope = scope.where(status: params[:status]) if params[:status].present?
      @records = scope.order(starts_at: :desc).offset((helpers.page_number - 1) * 25).limit(25)
    rescue Date::Error
      redirect_to patient_appointments_path, alert: "Enter valid filter dates."
    end

    private

    def load_definition
      @record_class = Appointment
      @fields = { patient_id: Patient, starts_at: :datetime, practitioner: :text, physician_id: :physician, status: :status, follow_up_of_id: Appointment }
      @collection_path = "/patient/appointments"
    end

    def record_params
      data = super
      if data[:physician_id].present? && !clinic_physicians.any? { |user| user.id.to_s == data[:physician_id] }
        raise ActiveRecord::RecordNotFound
      end
      if data[:status].present?
        allowed = if clinic_role == "physician"
          Appointment::STATUSES
        elsif clinic_role == "triage"
          %w[checked_in in_triage ready]
        else
          %w[requested scheduled checked_in ready cancelled no_show]
        end
        raise ActionController::BadRequest, "Status is not permitted in this workspace" unless allowed.include?(data[:status])
      end
      if clinic_role == "triage"
        data = data.slice(:status, :lock_version)
      end
      data
    end
  end
end
