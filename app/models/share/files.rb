# What the assistant is given of a share's files to recommend its card: its PDFs and pictures as they are, and what
# its Word and text files say, read as a card's video reads them (Topic::Animation::Files), within what one request
# carries. An audio or a video stays out: what it says goes as its transcript (Share::Recommendation).
class Share::Files < Topic::Animation::Files
  def initialize(share)
    @share = share
  end

  private
    def listed
      @share.blobs.reject { |blob| Transcript.heard?(blob) }.map { |blob| [ "Shared file \"#{blob.filename}\":", blob ] }
    end
end
