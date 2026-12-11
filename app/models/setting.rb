# What the app does for everyone, in one row (decision 125). Only the developer strategy's session and Mariano change
# it, from their Configuración.
class Setting < ApplicationRecord
  def self.current
    first_or_create!
  end

  # Whether the assistant offers its proposals: a card's (decision 63) and a company's tidying up (decision 117), with
  # everything that leads to them. Off, none of them shows.
  def self.proposals?
    current.proposals?
  end
end
