# A card's proposal: the note under the card that offers it, and its list of changes, each change's text before and
# after, with the words that differ marked, so a word changed in a long paragraph can be seen at once.
module ProposalsHelper
  # The cookie that keeps the offer of a proposal for `topic` away, once its × closed it (Topic::PROPOSAL_OFFER_CLOSED_DAYS).
  def proposal_offer_cookie(topic)
    "proposal_offer_closed_#{topic.id}"
  end

  # What the form that asks for one for a card carries, so it asks first in the modal (shared/confirm), as a company's
  # tidying up does: what it does, as the note under the card says it.
  def proposal_confirm
    scope = "topics.show"
    offer = tag.div(class: "confirm-offer") do
      icon(:spark) + tag.div(class: "offer-text") { tag.strong(t("#{scope}.offer")) + tag.span(t("#{scope}.offer_what")) }
    end
    { turbo_confirm: "#{t("#{scope}.offer")} #{t("#{scope}.offer_what")}", confirm_title: t("#{scope}.propose"),
      confirm_button: t("#{scope}.offer_go"), confirm_html: offer.to_str }
  end

  # `before` and `after` as HTML, word by word: what only `before` has goes in <del>, what only `after` has in <ins>.
  # Either may be nil, for a part added or taken off.
  def word_changes(before, after)
    old, new = [ before, after ].map { |text| text.to_s.split(/(\s+)/) }
    kept = common_words(old, new)
    [ marked(old, kept, :del), marked(new, kept, :ins) ]
  end

  private
    # For each side, the indexes of the words both have, in order (their longest common sequence).
    def common_words(old, new)
      lengths = Array.new(old.size + 1) { Array.new(new.size + 1, 0) }
      old.each_index.reverse_each do |i|
        new.each_index.reverse_each do |j|
          lengths[i][j] = old[i] == new[j] ? lengths[i + 1][j + 1] + 1 : [ lengths[i + 1][j], lengths[i][j + 1] ].max
        end
      end

      kept = [ Set.new, Set.new ]
      i = j = 0
      while i < old.size && j < new.size
        if old[i] == new[j]
          kept[0] << i
          kept[1] << j
          i += 1
          j += 1
        elsif lengths[i + 1][j] >= lengths[i][j + 1]
          i += 1
        else
          j += 1
        end
      end
      kept
    end

    # The words, with each run of the ones not kept (and the spaces between them) in one tag.
    def marked(words, kept, tag)
      own = kept[tag == :del ? 0 : 1]
      changed = words.each_index.map { |index| !own.include?(index) && words[index].present? }
      runs = words.each_index.slice_when { |a, b| run_of?(changed, words, a) != run_of?(changed, words, b) }
      safe_join(runs.map do |run|
        text = run.map { |index| words[index] }.join
        run_of?(changed, words, run.first) ? content_tag(tag, text) : text
      end)
    end

    # Whether the word at `index` belongs in a changed run: a changed word, or a space between two of them.
    def run_of?(changed, words, index)
      changed[index] || (words[index].blank? && changed[index - 1] && changed[index + 1] && index.positive?)
    end
end
