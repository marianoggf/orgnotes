require "test_helper"

class MCP::MessagesControllerTest < ActionDispatch::IntegrationTest
  setup { @token = OAuth::Token.issue(client: oauth_clients(:claude_code), user: users(:mariano))[:access_token] }

  def rpc(message, token: @token, headers: {})
    post mcp_url, params: message.to_json, headers: { "Content-Type" => "application/json", "Authorization" => ("Bearer #{token}" if token) }.compact.merge(headers)
  end

  test "without a token it's a 401 that says where to find out how to get one" do
    rpc({ jsonrpc: "2.0", id: 1, method: "initialize" }, token: nil)

    assert_response :unauthorized
    assert_equal %(Bearer resource_metadata="http://www.example.com/.well-known/oauth-protected-resource/mcp", scope="cards"), response.headers["WWW-Authenticate"]
  end

  test "an expired or unknown token is a 401 saying it's invalid" do
    travel 2.hours do
      rpc({ jsonrpc: "2.0", id: 1, method: "ping" })
    end

    assert_response :unauthorized
    assert_match 'error="invalid_token"', response.headers["WWW-Authenticate"]
  end

  test "a browser page from another origin is turned away" do
    rpc({ jsonrpc: "2.0", id: 1, method: "ping" }, headers: { "Origin" => "https://evil.example.com" })
    assert_response :forbidden

    rpc({ jsonrpc: "2.0", id: 1, method: "ping" }, headers: { "Origin" => "http://www.example.com" })
    assert_response :success
  end

  test "initialize tells Claude how to behave, in English, talking Spanish to the user" do
    rpc({ jsonrpc: "2.0", id: 1, method: "initialize", params: { protocolVersion: "2025-06-18", capabilities: {}, clientInfo: { name: "claude-code" } } })

    assert_response :success
    result = response.parsed_body["result"]
    assert_equal "2025-06-18", result["protocolVersion"]
    assert_equal({ "tools" => { "listChanged" => false }, "resources" => {}, "extensions" => { "io.modelcontextprotocol/ui" => {} } }, result["capabilities"])
    assert_equal "Affari Ferrari", result.dig("serverInfo", "title")
    assert_match "always talk to them in Spanish", result["instructions"]
    assert_match "ask the user before you write", result["instructions"]
    assert_match "Answer in one line", result["instructions"]
    assert_match "one short follow-up question", result["instructions"]
    assert_match "numbered list", result["instructions"]
    assert_match "Claude Opus 5.5 at high effort", result["instructions"]
    assert_match "\"Publicar\"", result["instructions"]
    assert_match "Only the user can publish", result["instructions"]
  end

  test "a notification gets no answer, and tools/list lists the eleven tools" do
    rpc({ jsonrpc: "2.0", method: "notifications/initialized" })
    assert_response :accepted
    assert_empty response.body

    rpc({ jsonrpc: "2.0", id: 2, method: "tools/list" })
    assert_equal %w[ list_organizations read_organization search_cards read_card show_cards create_card edit_card request_file_upload attach_files open_card publish_card ],
      response.parsed_body.dig("result", "tools").pluck("name")
    assert_equal "Poner archivos en una tarjeta", response.parsed_body.dig("result", "tools", 8, "title")
    assert_equal "Crear una tarjeta", response.parsed_body.dig("result", "tools", 5, "title")
  end

  test "a tool call answers with what the tool says, for the token's user" do
    rpc({ jsonrpc: "2.0", id: 3, method: "tools/call", params: { name: "read_card", arguments: { card_id: topics(:idea).id } } })

    result = response.parsed_body["result"]
    assert_equal false, result["isError"]
    assert_equal "Una idea suelta", JSON.parse(result.dig("content", 0, "text"))["title"]
  end

  test "a batch gets its answers together, and what isn't JSON is a parse error" do
    rpc([ { jsonrpc: "2.0", id: 1, method: "ping" }, { jsonrpc: "2.0", method: "notifications/initialized" }, { jsonrpc: "2.0", id: 2, method: "ping" } ])
    assert_equal [ 1, 2 ], response.parsed_body.pluck("id")

    post mcp_url, params: "{nope", headers: { "Content-Type" => "application/json", "Authorization" => "Bearer #{@token}" }
    assert_response :bad_request
    assert_equal(-32700, response.parsed_body.dig("error", "code"))
  end

  test "there's no stream to GET and no session to DELETE" do
    get mcp_url
    assert_response :method_not_allowed
    assert_equal "POST", response.headers["Allow"]

    delete mcp_url
    assert_response :method_not_allowed
  end
end
