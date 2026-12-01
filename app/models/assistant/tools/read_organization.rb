# Reads another organization in full: its profile and every topic. The one being talked about is already in
# the prompt.
class Assistant::Tools::ReadOrganization
  def initialize(conversation)
    @conversation = conversation
  end

  def definition
    {
      name: "read_organization",
      description: "Read another organization in the app in full: its profile and every topic (card), with their blocks. " \
        "The organization you're working on is already in your instructions.",
      input_schema: { type: "object", properties: { organization_id: { type: "string" } }, required: %w[ organization_id ], additionalProperties: false }
    }
  end

  def call(input)
    organization = Organization.find_by(slug: input["organization_id"].to_s)
    raise Assistant::Tools::Error, "There's no organization \"#{input["organization_id"]}\". They are: #{Organization.pluck(:slug).join(", ")}." unless organization

    organization.to_assistant(user: @conversation.user).to_json
  end
end
