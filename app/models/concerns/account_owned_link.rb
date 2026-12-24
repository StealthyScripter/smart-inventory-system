module AccountOwnedLink
  extend ActiveSupport::Concern

  class_methods do
    def account_owned_link(name)
      validate do
        linked = public_send(name)
        errors.add(name, "must belong to this business") if linked && linked.account_id != account_id
      end
    end
  end
end
