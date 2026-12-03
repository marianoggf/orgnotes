require "test_helper"

class LinearTest < ActiveSupport::TestCase
  setup do
    @linear = Linear.new
    @linear.define_singleton_method(:credentials) { { client_id: "id", client_secret: "secret" } }
  end

  test "it files in Triage in the user's name, with its type's label and the area's, and returns its address" do
    sent = nil
    answer = linear_answer(Net::HTTPOK, { data: { issueCreate: { success: true, issue: { url: "https://linear.app/marianoggf/issue/MAR-30" } } } })
    @linear.define_singleton_method(:deliver) { |input| sent = input; answer }

    url = @linear.file(title: "Título", description: "Cuerpo", user: users(:mariano), type: "Feature", area_label_id: "area")

    config = Rails.configuration.x.feedback_linear
    assert_equal "https://linear.app/marianoggf/issue/MAR-30", url
    assert_equal [ "Título", "Cuerpo", users(:mariano).name ], sent.values_at(:title, :description, :createAsUser)
    assert_equal [ config[:label_ids]["Feature"], "area" ], sent[:labelIds]
    assert_equal config.values_at(:team_id, :project_id, :state_id), sent.values_at(:teamId, :projectId, :stateId)
  end

  test "without a user it's the app's own issue" do
    sent = nil
    answer = linear_answer(Net::HTTPOK, { data: { issueCreate: { success: true, issue: { url: "https://linear.app/marianoggf/issue/MAR-31" } } } })
    @linear.define_singleton_method(:deliver) { |input| sent = input; answer }

    @linear.file(title: "T", description: "D", user: nil, type: "Bug")

    assert_nil sent[:createAsUser]
  end

  test "without the app's credentials nothing is filed" do
    @linear.define_singleton_method(:credentials) { nil }
    @linear.define_singleton_method(:deliver) { |_input| flunk "Linear was called" }

    assert_not @linear.configured?
    assert_nil @linear.file(title: "T", description: "D", user: users(:mariano), type: "Bug")
  end

  test "a Linear error fails the job, so it shows, even when it comes with a 200" do
    unauthorized = linear_answer(Net::HTTPUnauthorized, { errors: [ { message: "Authentication required" } ] })
    @linear.define_singleton_method(:deliver) { |_input| unauthorized }
    error = assert_raises(RuntimeError) { @linear.file(title: "T", description: "D", user: users(:mariano), type: "Bug") }
    assert_match "Linear answered 401", error.message

    not_created = linear_answer(Net::HTTPOK, { data: nil, errors: [ { message: "Entity not found" } ] })
    @linear.define_singleton_method(:deliver) { |_input| not_created }
    error = assert_raises(RuntimeError) { @linear.file(title: "T", description: "D", user: users(:mariano), type: "Bug") }
    assert_match "Entity not found", error.message
  end

  test "it keeps a file where Linear says, with the headers it asks for, and returns its address there" do
    asked, put = nil, nil
    answer = linear_answer(Net::HTTPOK, { data: { fileUpload: { success: true, uploadFile: {
      uploadUrl: "https://storage.example/put-here", assetUrl: "https://uploads.linear.app/abc/video.wav", headers: [ { key: "x-goog-content-length-range", value: "4,4" } ]
    } } } })
    @linear.define_singleton_method(:ask) { |query, **variables| asked = [ query, variables ]; answer }
    @linear.define_singleton_method(:put) { |file, data, content_type| put = [ file["uploadUrl"], data, content_type ] }

    assert_equal "https://uploads.linear.app/abc/video.wav", @linear.upload("RIFF", filename: "video.wav", content_type: "audio/wav")
    assert_equal [ Linear::UPLOAD, { contentType: "audio/wav", filename: "video.wav", size: 4 } ], asked
    assert_equal [ "https://storage.example/put-here", "RIFF", "audio/wav" ], put
  end

  test "a file Linear gives no place for fails, and without the app's credentials none is kept" do
    refused = linear_answer(Net::HTTPOK, { data: nil, errors: [ { message: "Not allowed" } ] })
    @linear.define_singleton_method(:ask) { |_query, **| refused }
    assert_match "Not allowed", assert_raises(RuntimeError) { @linear.upload("RIFF", filename: "video.wav", content_type: "audio/wav") }.message

    @linear.define_singleton_method(:credentials) { nil }
    @linear.define_singleton_method(:ask) { |_query, **| flunk "Linear was called" }
    assert_nil @linear.upload("RIFF", filename: "video.wav", content_type: "audio/wav")
  end

  private
    def linear_answer(kind, body)
      code = { Net::HTTPOK => "200", Net::HTTPUnauthorized => "401" }.fetch(kind)
      kind.new("1.1", code, "").tap do |response|
        response.instance_variable_set(:@body, body.to_json)
        response.instance_variable_set(:@read, true)
      end
    end
end
