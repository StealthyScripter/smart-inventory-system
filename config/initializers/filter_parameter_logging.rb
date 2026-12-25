# Be sure to restart your server when you modify this file.

# Configure parameters to be partially matched (e.g. passw matches password) and filtered from the log file.
# Use this to limit dissemination of sensitive information.
# See the ActiveSupport::ParameterFilter documentation for supported notations and behaviors.
Rails.application.config.filter_parameters += [
  :passw, :email, :secret, :token, :_key, :crypt, :salt, :certificate, :otp, :ssn, :cvv, :cvc
]

# Keep clinical and tenancy form contents out of request parameter logs.
Rails.application.config.filter_parameters += [:patient, :appointment, :consultation, :tenant]

Rails.application.config.filter_parameters += [:patient_observation, :patient_id, :q]

Rails.application.config.filter_parameters += [:patient_intake, :clinic_membership, :treatment_plan, :treatment_goal, :treatment_activity, :medication_record, :patient_invoice, :financial_entry, :clinical_release, :observation_review, :reason]

Rails.application.config.filter_parameters += [:notes, :reference_interval, :collection_context, :specimen_type, :device_method]

Rails.application.config.filter_parameters += [:property, :tenant_id, :property_id, :property_lease, :maintenance_request, :property_condition, :property_payment_event, :rent_entry, :body]

Rails.application.config.filter_parameters += [:files]
