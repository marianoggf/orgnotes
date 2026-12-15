# A recording (a WhatsApp voice note, an MP3, a phone's memo…), one for each block, that plays on the card under its
# file name.
class Block::Audio < Block
  self.shape = :files
  self.one_file = true
  self.named_files = true
  # What the file picker offers: any audio, and the usual extensions by name, for a computer that doesn't know one
  # of them is an audio (a WhatsApp voice note is .opus). Those play in every browser.
  PICKS = "audio/*,.opus,.ogg,.oga,.mp3,.m4a,.aac,.wav,.flac".freeze

  private
    def accepts?(content_type)
      content_type.to_s.start_with?("audio/")
    end
end
