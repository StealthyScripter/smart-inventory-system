class SuiteController < ApplicationController
  skip_before_action :require_login

  def company
  end

  def landing
    @product = params[:product]
  end
end
