module ApplicationCable
  class Connection < ActionCable::Connection::Base
    # Allow connections from localhost (for development/testing)
    # In production, you may want to restrict this to specific origins
    def connect
      # Accept all origins for now - can be restricted later if needed
    end
  end
end
