# frozen_string_literal: true

Devise.setup do |config|
  config.mailer_sender = Rails.application.config.x.mailer_from

  # ApplicationMailer gives the Devise emails the shared mailer layout.
  config.parent_mailer = "ApplicationMailer"

  require "devise/orm/active_record"

  # Use at least 10 stretches outside test. One stretch only speeds up the test suite.
  config.stretches = Rails.env.test? ? 1 : 12

  # Google and passkey sign-ins set a remember cookie, so the dashboard stays
  # signed in past the :timeoutable idle limit and after the browser closes.
  config.remember_for = 30.days

  # Someone who keeps using the dashboard is not asked to sign in every month.
  config.extend_remember_period = true

  # Hotwire/Turbo needs these statuses to render a failed form and follow a redirect.
  config.responder.error_status = :unprocessable_content
  config.responder.redirect_status = :see_other
end

# The password, confirmation, and unlock pages use the same centered layout as
# the sign-in page. Users::SessionsController sets its own layout.
Rails.application.config.to_prepare do
  [ Devise::PasswordsController, Devise::ConfirmationsController, Devise::UnlocksController ].each do |controller|
    controller.layout "sessions"
  end
end
