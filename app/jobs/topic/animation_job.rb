# Makes a card's video away from the request (Topic::Animation#make): Claude writes it, Piper says it, and the modal
# is told when it's ready.
class Topic::AnimationJob < ApplicationJob
  # The video was deleted, with its card or its user, before the job got to it.
  discard_on ActiveJob::DeserializationError

  def perform(animation)
    animation.make
  end
end
