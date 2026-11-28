require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production.
Bundler.require(*Rails.groups)

module Orgnotes
  class Application < Rails::Application
    # Initialize configuration defaults for originally generated Rails version.
    config.load_defaults 8.1

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # The app is in Argentine Spanish; the code stays in English.
    config.i18n.default_locale = :es
    config.i18n.available_locales = [ :es ]
    config.time_zone = "Buenos Aires"

    # Who may sign in. Everyone in the list has the same permissions.
    config.x.allowed_emails = %w[ marianoggf@gmail.com ]
    # Where a thumb down for the assistant is filed as an issue (Assistant::Feedback::Issue): the backlog of
    # orgnotes' Linear project, with the label of its type.
    config.x.feedback_linear = {
      team_id: "b65bdd6b-395d-42bd-8c11-eda9f38dda04",
      project_id: "c969a928-f62c-41ab-adef-ae7044f58e1b",
      state_id: "0f31c109-d7b4-4ede-b33d-9eefdc916c4b",
      label_ids: {
        "Bug" => "ee9c0afc-edce-42c3-a0eb-e137f4973577",
        "Feature" => "249b04f4-f62e-4894-aa95-9c267e3bd558",
        "Improvement" => "3e1e7435-45b4-4baa-8343-988b2d48e2d5"
      }
    }

    # Where the nightly backups go (Backup). Outside the app, since they hold the real data.
    config.x.backup_folder = ENV.fetch("ORGNOTES_BACKUP_DIR") { File.expand_path("~/orgnotes-backups") }

    # A new logo or file isn't an edit: "Actualizado" only moves when the details or the content change.
    config.active_storage.touch_attachment_records = false

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
