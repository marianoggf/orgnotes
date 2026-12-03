class Current < ActiveSupport::CurrentAttributes
  attribute :session, :user

  # Signed in, the user is the session's. Away from a request, the assistant's job and the connector set the user
  # alone, so what they save is in the name of whoever asked.
  def session=(session)
    super
    self.user = session&.user
  end
end
