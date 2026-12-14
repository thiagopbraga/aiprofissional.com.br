require "io/console"

namespace :identity do
  desc "Create or update the admin user: bin/rails identity:admin EMAIL=you@example.com (asks for the password)"
  task admin: :environment do
    email = ENV.fetch("EMAIL")
    # Prefer the interactive prompt: a PASSWORD=... argument ends up in shell
    # history and in Kamal's output.
    password = ENV["PASSWORD"].presence || IO.console&.getpass("Senha para #{email}: ")
    abort "Nenhuma senha informada." if password.blank?

    user = Identity::User.find_or_initialize_by(email_address: email)
    user.update!(password: password, password_confirmation: password)
    puts "Admin #{user.email_address} pronto."
  end
end
