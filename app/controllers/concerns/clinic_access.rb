module ClinicAccess
  extend ActiveSupport::Concern
  include ApplicationLocalTime
  included do
    helper_method :clinic_account, :clinic_membership, :clinic_role, :clinic_can?, :workspace_account, :clinic_physicians, :workspace_modules
  end

  private

  def clinic_memberships
    @clinic_memberships ||= begin
      scope = current_user.clinic_memberships.active.joins(:account).merge(Account.active)
      bound_account = request.env["smart_suite.website"]&.[]("account_id")
      scope = scope.where(account_id: bound_account) if bound_account
      scope.includes(:account).order(:id).to_a
    end
  end

  def clinic_membership
    if session[:clinic_membership_id].nil? && clinic_memberships.one? && clinic_memberships.first.roles.one?
      session[:clinic_membership_id] = clinic_memberships.first.id
      session[:clinic_role] = clinic_memberships.first.roles.first
    end
    clinic_memberships.find { |membership| membership.id == session[:clinic_membership_id] }
  end

  def clinic_account
    clinic_membership&.account
  end

  def clinic_role
    role = session[:clinic_role]
    role if clinic_membership&.roles&.include?(role)
  end

  def clinic_can?(permission)
    clinic_membership&.allows?(clinic_role, permission) || false
  end

  def workspace_account
    clinic_account
  end

  def workspace_modules
    { "Clinic dashboard" => "/patient", "Patients" => "/patient/patients", "Appointments" => "/patient/appointments" }
  end

  def clinic_physicians
    ClinicMembership.active.where(account: clinic_account).includes(:user).select { |entry| entry.roles.include?("physician") }.map(&:user)
  end

  def require_login
    redirect_to "/patient/sign_in" unless logged_in?
  end

  def require_clinic_access
    response.headers["Cache-Control"] = "no-store"
    response.headers["Referrer-Policy"] = "same-origin"
    return head :not_found if ENV["APP_PRODUCT"].present? && ENV["APP_PRODUCT"] != "patient"
    return redirect_to "/patient/sign_in" unless session[:patient_session_version] == current_user.patient_session_version
    if session[:clinic_membership_id].nil? && !(clinic_memberships.one? && clinic_memberships.first.roles.one?) && clinic_memberships.any?
      return redirect_to "/patient/workspace"
    end
    head :forbidden unless clinic_account && clinic_role
  end

  def require_business_access
    require_clinic_access
  end

  def clinic_invitation_requires_existing_password?(user)
    return false unless user
    provisioned_here = PatientAccess.where(account: clinic_account, user: user, requires_existing_password: false, activated_at: nil).exists? ||
      ClinicMembership.where(account: clinic_account, user: user, requires_existing_password: false, activated_at: nil).exists?
    used_identity = user.account_memberships.exists? || user.property_memberships.exists? || user.tenant_accesses.exists? ||
      user.clinic_memberships.active.exists? || user.patient_accesses.active.exists? ||
      user.clinic_memberships.where.not(activated_at: nil).exists? || user.patient_accesses.where.not(activated_at: nil).exists?
    !provisioned_here || used_identity
  end

  def require_clinic_permission(permission)
    head :forbidden unless clinic_can?(permission)
  end
end
