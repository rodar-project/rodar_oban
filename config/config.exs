import Config

# Default Oban config for development/testing.
# In production, configure via your application's config.
if config_env() == :test do
  config :rodar_oban, Oban, testing: :inline
end
