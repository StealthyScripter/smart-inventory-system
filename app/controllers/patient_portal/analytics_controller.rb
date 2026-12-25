require "csv"
module PatientPortal
  class AnalyticsController < BaseController
    before_action -> { require_clinic_permission(:analytics) }
    def index
      first = params[:from].present? ? Date.iso8601(params[:from]) : Date.current.beginning_of_month
      last = params[:to].present? ? Date.iso8601(params[:to]) : Date.current
      raise Date::Error if last < first
      if params[:physician_id].present? && !clinic_physicians.any? { |u| u.id.to_s == params[:physician_id] }
        raise ActiveRecord::RecordNotFound
      end
      raise ActionController::BadRequest if params[:status].present? && !Appointment::STATUSES.include?(params[:status])
      @report = ClinicAnalytics.new(clinic_account, from: first, to: last, physician_id: params[:physician_id], status: params[:status])
      if request.format.csv?
        csv = CSV.generate do |out|
          out << %w[section metric value period_start period_end]
          @report.metrics.each { |key, value| out << ["Practice", key, value.nil? ? "Unavailable" : value, first, last] }
          @report.finances.each do |currency, values|
            values.except("aging").each { |key, value| out << [currency, key, value.nil? ? "Unavailable" : value, first, last] }
            values["aging"].each { |key, value| out << [currency, "Aging #{key}", value, first, last] }
          end
          @report.definitions.each { |key, value| out << ["Definition", key, value, first, last] }
        end
        send_data csv, type: "text/csv", filename: "practice-summary.csv"
      end
    rescue Date::Error
      redirect_to patient_analytics_path, alert: "Enter an ordered valid date range."
    end
  end
end
