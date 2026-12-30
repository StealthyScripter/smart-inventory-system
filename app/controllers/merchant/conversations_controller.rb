module Merchant
  class ConversationsController < BaseController
    def index
      @conversations = Conversation.includes(:customer, :messages)
                                   .where(supplier: merchant_suppliers)
                                   .order(updated_at: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
      @conversations = @conversations.where(customer: current_user) if current_account_membership(current_merchant_account)&.role == "employee"
    end
  end
end
