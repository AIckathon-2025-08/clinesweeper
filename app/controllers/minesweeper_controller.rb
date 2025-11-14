class MinesweeperController < ApplicationController
  def index
    # Render the Minesweeper game view
  end

  def state
    game = McpController.current_game
    if game
      render json: {
        field: game.render_field,
        state: game.game_state_info
      }
    else
      render json: { field: nil, state: nil }
    end
  end
end

