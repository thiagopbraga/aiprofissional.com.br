# Identity seeds: a local admin for development (admin@example.com / password).
if Rails.env.development?
  Identity::User.find_or_create_by!(email_address: "admin@example.com") do |user|
    user.password = "password"
  end
end
