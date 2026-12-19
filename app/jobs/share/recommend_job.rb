# Three cards more for a share (Share#recommend): transcribing a voice note and asking Claude take longer than a
# request should, so the page waits and is told over its stream. One round at a time per share.
class Share::RecommendJob < ApplicationJob
  limits_concurrency to: 1, key: ->(share) { share }

  def perform(share)
    share.recommend
  end
end
