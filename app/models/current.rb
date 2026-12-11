class Current < ActiveSupport::CurrentAttributes
  attribute :session, :user
  # The browser tab a change on a card's form came from, which already shows it: the others with the form open are
  # shown it (Topic#show_editors, decision 129). Away from a request there's none, and every tab is shown it.
  attribute :tab

  # Signed in, the user is the session's. Away from a request, the assistant's job and the connector set the user
  # alone, so what they save is in the name of whoever asked.
  def session=(session)
    super
    self.user = session&.user
  end
end
