# Idempotent: safe to run in every environment.
# Each pack owns its seeds (packs/*/db/seeds.rb); identity runs before content.
%w[identity content].each do |pack|
  seeds = Rails.root.join("packs", pack, "db", "seeds.rb")
  load seeds if seeds.exist?
end
