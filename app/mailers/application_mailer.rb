class ApplicationMailer < ActionMailer::Base
  # The sender domain must be verified in Resend.
  default from: ENV.fetch("MAIL_FROM", "AI Profissional <newsletter@aiprofissional.com.br>")
  layout "mailer"
end
