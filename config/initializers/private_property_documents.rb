# Public product images keep their existing URLs. Property files are served only
# through the scoped Property document controller, including signed URL attempts.
module PrivatePropertyBlobGuard
  extend ActiveSupport::Concern
  included do
    before_action :deny_private_property_blob
  end
  private
  def deny_private_property_blob
    head :not_found if @blob&.attachments&.exists?(record_type: "PropertyDocument")
  end
end
Rails.application.config.to_prepare do
  [ActiveStorage::Blobs::RedirectController, ActiveStorage::Blobs::ProxyController,
    ActiveStorage::Representations::RedirectController, ActiveStorage::Representations::ProxyController].each do |controller|
    controller.include(PrivatePropertyBlobGuard) unless controller < PrivatePropertyBlobGuard
  end
end

module PrivatePropertyDiskGuard
  extend ActiveSupport::Concern
  included do
    before_action :deny_private_property_disk
  end
  private
  def deny_private_property_disk
    key = action_name == "show" ? decode_verified_key : decode_verified_token
    return unless key
    blob = ActiveStorage::Blob.find_by(key: key[:key])
    head :not_found if blob&.attachments&.exists?(record_type: "PropertyDocument")
  end
end
Rails.application.config.to_prepare do
  ActiveStorage::DiskController.include(PrivatePropertyDiskGuard) unless ActiveStorage::DiskController < PrivatePropertyDiskGuard
end
