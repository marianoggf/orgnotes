# A file on its way from Claude to a card (decision 123). The connector can't carry a file's bytes: Claude would have
# to write them out as text. So request_file_upload gives Claude a link for each file, Claude sends the file to its
# link from wherever it has it (MCP::UploadsController), and attach_files puts on the card the ones that arrived.
#
# An upload is a stored file (a blob) that starts empty and attached to nothing, and notes who it's for and which
# card. Its link holds the blob's signed id: it lasts LINK_LASTS and takes one file.
module MCP::Upload
  LINK_LASTS = 30.minutes

  # The link already took its file.
  class Used < StandardError; end
  # Nothing came with the request.
  class Empty < StandardError; end

  # An upload of `user`'s for `topic`, waiting for the file called `name`.
  def self.start(user:, topic:, name:)
    ActiveStorage::Blob.create!(filename: name, byte_size: 0, checksum: Digest::MD5.base64digest(""), metadata: { "upload" => owner(user, topic) })
  end

  # What its link ends in.
  def self.token(blob)
    blob.signed_id(purpose: :upload, expires_in: LINK_LASTS)
  end

  # Stores the file that came to a link. Returns its upload, or nil when the link isn't one or ran out.
  def self.receive(token, io)
    blob = ActiveStorage::Blob.find_signed(token.to_s, purpose: :upload) or return
    raise Used if arrived?(blob)
    raise Empty if io.size.zero?

    blob.upload(io)
    blob.tap(&:save!)
  end

  # The upload `id` names, when it's `user`'s for `topic` and isn't on a card yet.
  def self.find(id, user:, topic:)
    ActiveStorage::Blob.unattached.find_by(id: id.to_s).then { |blob| blob if blob && blob.metadata["upload"] == owner(user, topic) }
  end

  def self.arrived?(blob)
    blob.byte_size.positive?
  end

  def self.owner(user, topic)
    { "user" => user.id, "card" => topic.id }
  end
  private_class_method :owner
end
