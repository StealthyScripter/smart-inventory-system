module PatientPortal
  class ChartsController < BaseController
    before_action :load_chart
    SECTIONS = { "information" => :directory, "flowsheets" => :vital_signs, "results" => :observations,
      "mar" => :medications, "notes" => :clinical_read, "visits" => :appointments, "prevention" => :clinical_read }.freeze

    def show
      if @section.in?(%w[flowsheets results])
        prepare_flowsheet
      elsif @section == "visits"
        @appointments = @patient.appointments.where(status: %w[requested scheduled checked_in in_triage ready]).includes(:physician).order(:starts_at).offset((helpers.page_number - 1) * 25).limit(25)
        @consultations = if clinic_can?(:clinical_read)
          drafts = @patient.consultations.current.where(status: "draft").includes(:author).order(Arel.sql("COALESCE(started_at, occurred_at) ASC")).offset((helpers.page_number - 1) * 25).limit(25)
          completed = @patient.consultations.current.where(status: "completed").includes(:author).order(Arel.sql("COALESCE(completed_at, occurred_at) DESC")).offset((helpers.page_number - 1) * 25).limit(25)
          drafts.to_a + completed.to_a
        else
          []
        end
      elsif @section == "notes"
        @consultations = @patient.consultations.includes(:author, :correction).order(occurred_at: :desc).offset((helpers.page_number - 1) * 25).limit(25)
        @plans = @patient.treatment_plans.includes(:physician).order(updated_at: :desc)
      elsif @section == "mar"
        @medications = @patient.medication_records.includes(:prescriber, :recorder).order(updated_at: :desc)
      end
    rescue Date::Error
      render plain: "Enter valid date filters", status: :bad_request
    end

    def create
      return head :not_found unless @section.in?(%w[flowsheets results])
      raw = params.require(:flowsheet)
      raise ActionController::BadRequest, "Use an observation form" unless raw.is_a?(ActionController::Parameters)
      data = raw.permit(:token, :observed_at, :notes, entries: PatientFlowsheet.types(@section, clinical: clinic_can?(:observations)).to_h { |type| [type, [:value, :unit, :low, :high, :range_source, :range_confirmed, :use_practice_range, :catalog_version]] }).to_h
      # Reject unsupported row identities instead of silently dropping them.
      submitted = params.dig(:flowsheet, :entries)
      if submitted && (!submitted.is_a?(ActionController::Parameters) || (submitted.keys - PatientFlowsheet.types(@section, clinical: clinic_can?(:observations))).any?)
        return head :forbidden
      end
      PatientFlowsheet.record(patient: @patient, actor: current_user, role: clinic_role, section: @section, data: data)
      redirect_to patient_chart_path(@patient, section: @section), status: :see_other, notice: "Observations recorded."
    rescue PatientFlowsheet::Invalid, ActiveRecord::RecordInvalid => error
      @recording_error = error.message
      @submitted_flowsheet = params[:flowsheet]
      prepare_flowsheet
      render :show, status: :unprocessable_content
    end

    private

    def load_chart
      @patient = Patient.where(account: clinic_account).find(params[:patient_id])
      @section = params[:section]
      permission = SECTIONS[@section]
      return head :not_found unless permission
      allowed = clinic_can?(permission) || (@section == "flowsheets" && clinic_can?(:observations))
      head :forbidden unless allowed
    end

    def prepare_flowsheet
      @recording = params[:record] == "1" || @recording_error.present?
      @allowed_types = PatientFlowsheet.types(@section, clinical: clinic_can?(:observations))
      @catalog_settings = ClinicalMeasurementSetting.where(account: clinic_account).index_by(&:measurement_type)
      @history_types = @allowed_types
      @allowed_types = @allowed_types.reject { |type| @catalog_settings[type]&.available == false }
      @measurement_types = @history_types
      scope = @patient.patient_observations.where(measurement_type: @measurement_types)
      if clinic_can?(:observations)
        scope = scope.or(@patient.patient_observations.where(measurement_type: "flowsheet_note", collection_context: "clinical_grid:#{@section}"))
      end
      scope = scope.where(observed_at: Date.iso8601(params[:from].to_s).beginning_of_day..) if params[:from].present?
      scope = scope.where(observed_at: ..Date.iso8601(params[:to].to_s).end_of_day) if params[:to].present?
      @chart_observations = scope.current.includes(:recorder, :observation_reviews).order(observed_at: :desc, id: :desc)
      unless @recording
        recorded_types = @chart_observations.reorder(nil).distinct.pluck(:measurement_type)
        @measurement_types = @section == "results" ? (@history_types & recorded_types) : (@history_types & (PatientMeasurements::VITAL_TYPES + recorded_types))
      end
      @column_times = @chart_observations.except(:includes).distinct.reorder(observed_at: :desc).offset((helpers.page_number - 1) * 12).limit(12).pluck(:observed_at)
      @grid_records = @chart_observations.where(observed_at: @column_times).to_a.group_by { |r| [r.measurement_type, r.observed_at] }
      if params[:measurement_type].present? && @history_types.include?(params[:measurement_type])
        @selected_type = params[:measurement_type]
        @trend_records = scope.current.where(measurement_type: @selected_type).includes(:recorder, :observation_reviews).order(:observed_at, :id)
        @trend_series = PatientTrend.series(@trend_records.calculable)
      end
    end
  end
end
