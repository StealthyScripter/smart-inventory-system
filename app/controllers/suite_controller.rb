class SuiteController < ApplicationController
  skip_before_action :require_login
  layout "suite_public", only: :company

  def company
  end

  def landing
    @product = params[:product]
  end
end
