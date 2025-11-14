class MinesweeperChannel < ApplicationCable::Channel
  def subscribed
    stream_from "minesweeper_game"
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
  end
end
