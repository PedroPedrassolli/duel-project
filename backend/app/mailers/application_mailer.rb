class ApplicationMailer < ActionMailer::Base
  default from: -> { email_address_with_name(ENV.fetch("MAIL_FROM", "nao-responda@gx-project.invalid"), NewEras.brand) }
end
