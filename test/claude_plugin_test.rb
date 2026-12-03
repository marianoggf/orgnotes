require "test_helper"

# The Claude plugins in claude_plugin/, published to the public repo marianoggf/affari-ferrari (decision 82): its
# marketplace lists them; affari-ferrari points at the app's connector in production and its skill is
# /affari-ferrari; affari-ferrari-local brings only /affari-ferrari-local, for the connector a developer adds by hand.
class ClaudePluginTest < ActiveSupport::TestCase
  ROOT = Rails.root.join("claude_plugin")
  PLUGIN = ROOT.join("plugins/affari-ferrari")
  LOCAL = ROOT.join("plugins/affari-ferrari-local")

  test "the marketplace lists the production plugin and the local one" do
    marketplace = JSON.parse(ROOT.join(".claude-plugin/marketplace.json").read)
    assert_equal [ [ "affari-ferrari", "./plugins/affari-ferrari" ], [ "affari-ferrari-local", "./plugins/affari-ferrari-local" ] ],
      marketplace["plugins"].map { |plugin| plugin.values_at("name", "source") }
  end

  test "the production plugin brings the production connector and /affari-ferrari" do
    assert_equal "affari-ferrari", JSON.parse(PLUGIN.join(".claude-plugin/plugin.json").read)["name"]

    assert_equal({ "type" => "http", "url" => "https://#{Rails.configuration.x.host}/mcp" }, JSON.parse(PLUGIN.join(".mcp.json").read).dig("mcpServers", "affari-ferrari"))

    assert_match(/\A---\nname: affari-ferrari\n/, PLUGIN.join("skills/affari-ferrari/SKILL.md").read)
  end

  test "the app's address is the one kamal-proxy serves, and nothing in the app reads deploy.yml, which isn't in the image" do
    assert_equal YAML.load_file(Rails.root.join("config/deploy.yml")).dig("proxy", "host"), Rails.configuration.x.host
    assert_includes Rails.root.join(".dockerignore").read, "/config/deploy*.yml"
    assert_empty Dir[Rails.root.join("{app,lib,config}/**/*.{rb,erb}")].select { |file| File.read(file).include?(%("config/deploy)) }
  end

  test "the local plugin brings only /affari-ferrari-local, which uses the local connector" do
    assert_equal "affari-ferrari-local", JSON.parse(LOCAL.join(".claude-plugin/plugin.json").read)["name"]
    assert_not LOCAL.join(".mcp.json").exist?

    skill = LOCAL.join("skills/affari-ferrari-local/SKILL.md").read
    assert_match(/\A---\nname: affari-ferrari-local\n/, skill)
    assert_includes skill, "`affari-ferrari-local`"
  end
end
