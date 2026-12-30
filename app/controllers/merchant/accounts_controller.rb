module Merchant
  # Choosing an account requires a login but cannot require an existing selection.
  class AccountsController < ApplicationController
    layout "inventory_selection"
    def index
      @memberships = merchant_memberships
      head :forbidden if @memberships.empty?
    end

    def update
      membership = merchant_memberships.find { |entry| entry.account_id.to_s == params[:account_id] }
      return head :forbidden unless membership

      session[:merchant_account_id] = membership.account_id
      redirect_to(suite_product ? suite_workspace_path(suite_product) : merchant_root_path, status: :see_other)
    end
  end
end
