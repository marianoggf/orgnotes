require "test_helper"

# The Claude plugin in claude_plugin/, published to the public repo marianoggf/affari-ferrari (decision 77): its
# marketplace lists it, it points at the app's connector in production, and its skill is /affari-ferrari.
class ClaudePluginTest < ActiveSupport::TestCase
  ROOT = Rails.root.join("claude_plugin")
  PLUGIN = ROOT.join("plugins/affari-ferrari")

  test "the marketplace lists the plugin, which brings the production connector and /affari-ferrari" do
    marketplace = JSON.parse(ROOT.join(".claude-plugin/marketplace.json").read)
    assert_equal [ [ "affari-ferrari", "./plugins/affari-ferrari" ] ], marketplace["plugins"].map { |plugin| plugin.values_at("name", "source") }

    assert_equal "affari-ferrari", JSON.parse(PLUGIN.join(".claude-plugin/plugin.json").read)["name"]

    host = YAML.load_file(Rails.root.join("config/deploy.yml")).dig("proxy", "host")
    assert_equal({ "type" => "http", "url" => "https://#{host}/mcp" }, JSON.parse(PLUGIN.join(".mcp.json").read).dig("mcpServers", "affari-ferrari"))

    assert_match(/\A---\nname: affari-ferrari\n/, PLUGIN.join("skills/affari-ferrari/SKILL.md").read)
  end
end
