module PatientPortal
  module Care
    class RecordsController < BaseController
      SECTIONS = %w[information trends results medications visits education].freeze
      def show
        @section = params[:section]
        return head :not_found unless SECTIONS.include?(@section)
        @patient = care_patient
        if @section.in?(%w[trends results])
          released = care_patient.patient_observations.where(id: ClinicalRelease.released.where(patient: care_patient, record_type: "PatientObservation").select(:record_id))
            .where(id: ObservationReview.latest.where(status: "verified").select(:patient_observation_id))
          own = care_patient.patient_observations.where(patient_reported: true, recorder: current_user)
          @observations = released.or(own).current.includes(:recorder, :observation_reviews).order(observed_at: :desc, id: :desc)
          @observations = @observations.where(measurement_type: PatientFlowsheet::LAB_TYPES) if @section == "results"
          @observations = @observations.where(observed_at: Date.iso8601(params[:from].to_s).beginning_of_day..) if params[:from].present?
          @observations = @observations.where(observed_at: ..Date.iso8601(params[:to].to_s).end_of_day) if params[:to].present?
          if params[:measurement_type].present?
            return head :bad_request unless PatientMeasurements.types.include?(params[:measurement_type])
            @selected_type = params[:measurement_type]
            @trend_records = @observations.where(measurement_type: @selected_type).reorder(:observed_at, :id)
            @trend_series = PatientTrend.series(@trend_records.calculable)
          end
          @column_times = @observations.except(:includes).distinct.reorder(observed_at: :desc).offset((helpers.page_number - 1) * 12).limit(12).pluck(:observed_at)
          @grid_records = @observations.where(observed_at: @column_times).to_a.group_by { |r| [r.measurement_type, r.observed_at] }
          @measurement_types = @observations.except(:includes).distinct.reorder(:measurement_type).pluck(:measurement_type)
        elsif @section == "medications"
          @medications = care_patient.medication_records.select(&:released_to_patient?)
        elsif @section == "visits"
          @visits = care_patient.consultations.where(status: "completed", id: ClinicalRelease.released.where(patient: care_patient, record_type: "Consultation").select(:record_id)).includes(:author).order(occurred_at: :desc)
        elsif @section == "education"
          @plans = care_patient.treatment_plans.includes(:treatment_activities, :treatment_goals).select(&:released_to_patient?)
        end
      rescue Date::Error
        render plain: "Enter valid dates", status: :bad_request
      end
    end
  end
end
