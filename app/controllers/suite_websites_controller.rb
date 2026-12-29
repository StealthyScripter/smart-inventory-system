class SuiteWebsitesController < ApplicationController
  skip_before_action :require_login
  layout "suite_public"
  before_action :load_website

  def show
    if @kind.in?(%w[property healthcare])
      # Public text is never pulled from private organization/property attributes.
      @name = @public_information["name"].presence || "Information coming soon"
      render :organization
    elsif @kind == "company"
      render "suite/company"
    else
      @public_product = @kind == "property_software" ? "property" : "patient"
      render :product
    end
  end

  def photograph
    return head :not_found unless request.path == @public_information["photograph"]
    root = ENV["SUITE_PUBLIC_ASSETS_ROOT"]
    return head :not_found if root.blank?
    directory = File.realpath(root)
    path = File.realpath(File.join(directory, File.basename(@public_information.fetch("photograph"))))
    return head :not_found unless path.start_with?("#{directory}/")
    send_file path, disposition: "inline"
  rescue Errno::ENOENT
    head :not_found
  end

  private

  def load_website
    @website = request.env[SuiteWebsites::ENV_KEY]
    return head :not_found unless @website
    @kind = @website.fetch("kind")
    @public_information = @website.fetch("public")
    if @kind.in?(%w[property healthcare])
      account = Account.active.find(@website.fetch("account_id"))
      Property.where(account: account, archived: false).find(@website.fetch("property_id")) if @kind == "property"
    end
  end
end
