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
    config.x.allowed_emails = %w[
      marianoggf@gmail.com
      crisnamama@gmail.com
      nataliagonzalezferrari@gmail.com
      mauricio.csir@gmail.com
    ]
    # The app's address in production. config/deploy.yml says it too, for kamal-proxy, but isn't in the image
    # (.dockerignore), so the app reads it from here.
    config.x.host = "affariferrari.family"
    # The code's revision, kept with what users report: Kamal sets it on the server; in development it's the checkout's.
    config.x.revision = ENV.fetch("KAMAL_VERSION") { `git rev-parse --short HEAD 2>/dev/null`.strip.presence }
    # Where a thumb down for the assistant (Assistant::Feedback::Issue) and what a user sends from the footer
    # (Feedback::Issue) are filed as issues (Linear): the Triage of
    # orgnotes' Linear project, with the label of its type.
    config.x.feedback_linear = {
      team_id: "b65bdd6b-395d-42bd-8c11-eda9f38dda04",
      project_id: "c969a928-f62c-41ab-adef-ae7044f58e1b",
      state_id: "efc9906f-14bc-4033-9720-fc73ae63a1c2",
      label_ids: {
        "Bug" => "ee9c0afc-edce-42c3-a0eb-e137f4973577",
        "Feature" => "249b04f4-f62e-4894-aa95-9c267e3bd558",
        "Polish" => "4b353967-21a6-4b88-800e-87a332eaa482"
      },
      area_label_id: "e4352116-16b3-46cc-aa58-77c872f79587",
      infra_label_id: "8884dda1-bda8-45bd-8898-58a9cc7df81e"
    }

    # Where the nightly backups go (Backup). Outside the app, since they hold the real data.
    # Piper, the voice of the cards' videos (decision 92): the program and Daniela's voice file. The Docker image
    # has them in /usr/local/piper; on a Mac, the program is installed with pip (`pip install piper-tts`).
    config.x.piper = {
      bin: ENV.fetch("PIPER_BIN") { File.expand_path("~/.local/share/piper/venv/bin/piper") },
      voice: ENV.fetch("PIPER_VOICE") { File.expand_path("~/.local/share/piper/es_AR-daniela-high.onnx") }
    }
    config.x.backup_folder =ENV.fetch("ORGNOTES_BACKUP_DIR") { File.expand_path("~/orgnotes-backups") }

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
