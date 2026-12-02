module ApplicationCable
  # Only someone signed in gets live updates, through the same session cookie as the pages, while it isn't locked
  # (decision 76).
  class Connection < ActionCable::Connection::Base
    identified_by :current_user

    def connect
      set_current_user || reject_unauthorized_connection
    end

    private
      def set_current_user
        if (session = Session.find_by(id: cookies.signed[:session_id])) && !session.locked?
          self.current_user = session.user
        end
      end
  end
end
