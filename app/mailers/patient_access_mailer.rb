class PatientAccessMailer < ApplicationMailer
  def password_reset
    @reset_url = params[:reset_url]
    mail(to: params[:user].email, subject: "Smart Patient password recovery")
  end
end
