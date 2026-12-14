namespace :identity do
  desc "Create or update the admin user: bin/rails identity:admin EMAIL=you@example.com PASSWORD=secret"
  task admin: :environment do
    email, password = ENV.fetch("EMAIL"), ENV.fetch("PASSWORD")
    user = Identity::User.find_or_initialize_by(email_address: email)
    user.update!(password: password, password_confirmation: password)
    puts "Admin #{user.email_address} pronto."
  end
end
