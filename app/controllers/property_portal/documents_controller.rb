module PropertyPortal
  class DocumentsController < BaseController
    def show
      document = PropertyDocument.where(account: property_account).includes(:record).find(params[:id])
      return head :not_found unless property_manager? || PropertyVisibility.allowed?(document.record, property_tenant, current_user)
      response.headers["X-Content-Type-Options"] = "nosniff"
      response.headers["Content-Security-Policy"] = "sandbox; default-src 'none'"
      send_data document.file.download, filename: document.file.filename.to_s, type: document.file.content_type,
        disposition: params[:view] == "1" && document.file.content_type.in?(%w[image/png image/jpeg image/webp application/pdf]) ? "inline" : "attachment"
    end
  end
end
