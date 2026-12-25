class WorkspacesController < ApplicationController
  def show
    @can_operate = merchant_memberships.any? || legacy_supplier_merchant? || can_access_back_office?
  end

  def update
    case params[:workspace]
    when "shopping"
      return head :forbidden unless current_user.customer? || current_customer_account
      session[:inventory_workspace] = "shopping"
      redirect_to catalog_path, status: :see_other
    when "operations"
      return head :forbidden unless merchant_memberships.any? || legacy_supplier_merchant? || can_access_back_office?
      session[:inventory_workspace] = "operations"
      destination = if current_merchant_account || legacy_supplier_merchant?
        merchant_root_path
      elsif merchant_memberships.any?
        merchant_accounts_path
      else
        dashboard_path
      end
      redirect_to destination, status: :see_other
    else
      head :unprocessable_content
    end
  end
end
