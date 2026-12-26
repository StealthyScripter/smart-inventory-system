module Merchant
  class ConversationsController < BaseController
    def index
      @conversations = Conversation.includes(:customer, :messages)
                                   .where(supplier: merchant_suppliers)
                                   .order(updated_at: :desc).offset(([params[:page].to_i, 1].max - 1) * 25).limit(25)
    end
  end
end
