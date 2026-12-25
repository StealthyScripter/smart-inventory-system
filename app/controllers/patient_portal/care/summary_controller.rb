module PatientPortal
  module Care
    class SummaryController < BaseController
      def index
        @appointments = care_patient.appointments.order(starts_at: :desc).limit(25)
      end
    end
  end
end
