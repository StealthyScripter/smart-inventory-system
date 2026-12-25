class PropertyAccessMailer < ApplicationMailer
  def password_reset
    @reset_url = params[:reset_url]
    mail(to: params[:user].email, subject: "Smart Property password recovery")
  end
end
