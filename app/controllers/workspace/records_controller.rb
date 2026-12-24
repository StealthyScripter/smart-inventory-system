module Workspace
  class RecordsController < BaseController
    before_action :load_definition

    def index
      @records = records.order(id: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
      render "workspace/records/index"
    end

    def new
      @record = records.new
      render "workspace/records/form"
    end

    def create
      @record = records.new(record_params)
      @record.author = current_user if @record.is_a?(Consultation)
      save_record
    end

    def edit
      @record = records.find(params[:id])
      render "workspace/records/form"
    end

    def update
      @record = records.find(params[:id])
      @record.assign_attributes(record_params)
      save_record
    end

    private

    def records
      @record_class.where(account: workspace_account)
    end

    def record_params
      data = params.require(@record_class.model_name.param_key).permit(*@fields.keys, :lock_version)
      @fields.each do |name, type|
        type.where(account: workspace_account).find(data[name]) if type.is_a?(Class) && data[name].present?
      end
      data
    end

    def save_record
      if @record.save
        redirect_to @collection_path, notice: "Saved.", status: :see_other
      else
        render "workspace/records/form", status: :unprocessable_content
      end
    rescue ActiveRecord::StaleObjectError, ActiveRecord::RecordNotUnique
      @record.errors.add(:base, "This record changed or already exists. Reload the list before trying again.")
      render "workspace/records/form", status: :conflict
    end
  end
end
