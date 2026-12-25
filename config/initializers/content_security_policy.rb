# Be sure to restart your server when you modify this file.

# Define an application-wide content security policy.
# See the Securing Rails Applications Guide for more information:
# https://guides.rubyonrails.org/security.html#content-security-policy-header

Rails.application.configure do
  # Importmap's inline map/module tags need an explicit nonce. Keep it stable
  # within the encrypted session so Turbo navigations can load matching modules.
  config.content_security_policy_nonce_generator = ->(request) { request.session[:csp_nonce] ||= SecureRandom.base64(24) }
  config.content_security_policy_nonce_directives = %w[script-src]
  config.content_security_policy do |policy|
    policy.default_src :self
    policy.font_src :self, :https, :data
    policy.img_src :self, :https, :data
    policy.object_src :none
    policy.script_src :self, :https
    policy.style_src :self, :https, :unsafe_inline
    policy.connect_src :self
    policy.frame_ancestors :self
    policy.form_action :self
    policy.base_uri :self
  end
end
