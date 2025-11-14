require 'set'

class MinesweeperGame
  attr_reader :width, :height, :mines_count, :game_state, :field, :revealed, :markers, :game_over, :won

  def initialize(width, height, mines_count)
    @width = width
    @height = height
    @mines_count = mines_count
    @revealed = Set.new
    @markers = {} # { [row, col] => :mine or :question }
    @game_over = false
    @won = false
    @field = Array.new(height) { Array.new(width, 0) }
    @mines = Set.new
    
    generate_mines
    calculate_numbers
  end

  def make_move(row, col, action)
    return { error: 'Game is over' } if @game_over || @won
    return { error: 'Invalid coordinates' } unless valid_coordinates?(row, col)
    
    case action
    when 'reveal'
      reveal_cell(row, col)
    when 'mark'
      toggle_marker(row, col, :mine)
    when 'question'
      toggle_marker(row, col, :question)
    when 'unmark'
      @markers.delete([row, col])
    else
      return { error: "Invalid action: #{action}. Use 'reveal', 'mark', 'question', or 'unmark'" }
    end
    
    check_win_condition
    
    {
      field: render_field,
      state: game_state_info
    }
  end

  def render_field
    lines = []
    
    # Header row with column numbers
    header = "^ " + (0...@width).map(&:to_s).join(" ")
    lines << header
    
    # Game rows
    @height.times do |row|
      row_label = ('A'.ord + row).chr
      row_data = []
      
      @width.times do |col|
        cell = get_display_cell(row, col)
        row_data << cell
      end
      
      lines << "#{row_label} #{row_data.join(' ')}"
    end
    
    lines.join("\n")
  end

  def game_state_info
    mine_markers_count = @markers.values.count(:mine)
    
    info = {
      markers_placed: mine_markers_count,
      total_mines: @mines_count,
      game_status: status
    }
    
    if @won
      info[:message] = "🎉 Congratulations! You've cleared the minefield!"
    elsif @game_over
      info[:message] = "💥 Game Over! You hit a mine. Better luck next time!"
    end
    
    info
  end

  private

  def generate_mines
    total_cells = @width * @height
    raise ArgumentError, "Too many mines for field size" if @mines_count >= total_cells
    
    while @mines.size < @mines_count
      row = rand(@height)
      col = rand(@width)
      @mines.add([row, col])
    end
  end

  def calculate_numbers
    @height.times do |row|
      @width.times do |col|
        next if @mines.include?([row, col])
        
        count = count_adjacent_mines(row, col)
        @field[row][col] = count
      end
    end
  end

  def count_adjacent_mines(row, col)
    count = 0
    (-1..1).each do |dr|
      (-1..1).each do |dc|
        next if dr == 0 && dc == 0
        
        nr = row + dr
        nc = col + dc
        
        count += 1 if valid_coordinates?(nr, nc) && @mines.include?([nr, nc])
      end
    end
    count
  end

  def reveal_cell(row, col)
    return if @revealed.include?([row, col])
    return if @markers.key?([row, col])
    
    if @mines.include?([row, col])
      @game_over = true
      @revealed.add([row, col])
      return
    end
    
    @revealed.add([row, col])
    
    # Auto-reveal adjacent cells if this cell is empty (0)
    if @field[row][col] == 0
      reveal_adjacent_cells(row, col)
    end
  end

  def reveal_adjacent_cells(row, col)
    (-1..1).each do |dr|
      (-1..1).each do |dc|
        next if dr == 0 && dc == 0
        
        nr = row + dr
        nc = col + dc
        
        if valid_coordinates?(nr, nc) && !@revealed.include?([nr, nc]) && !@markers.key?([nr, nc])
          @revealed.add([nr, nc])
          
          # Recursively reveal if it's also a 0
          if @field[nr][nc] == 0
            reveal_adjacent_cells(nr, nc)
          end
        end
      end
    end
  end

  def toggle_marker(row, col, type)
    return if @revealed.include?([row, col])
    
    if @markers[[row, col]] == type
      @markers.delete([row, col])
    else
      @markers[[row, col]] = type
    end
  end

  def get_display_cell(row, col)
    coord = [row, col]
    is_mine = @mines.include?(coord)
    
    # Show exploded mine if game over and this is the mine that was hit
    if @game_over && is_mine && @revealed.include?(coord)
      return 'X'
    end
    
    # If game over or won, show all mines as '!' (except the exploded one)
    if (@game_over || @won) && is_mine && !@revealed.include?(coord)
      return '!'
    end
    
    # Show marker if present
    if @markers.key?(coord)
      return @markers[coord] == :mine ? '!' : '?'
    end
    
    # Show revealed cell
    if @revealed.include?(coord)
      return @field[row][col].to_s
    end
    
    # Unopened cell
    '.'
  end

  def check_win_condition
    # Win if all non-mine cells are revealed
    total_cells = @width * @height
    non_mine_cells = total_cells - @mines_count
    
    if @revealed.size == non_mine_cells && !@game_over
      @won = true
    end
  end

  def valid_coordinates?(row, col)
    row >= 0 && row < @height && col >= 0 && col < @width
  end

  def status
    return 'won' if @won
    return 'game_over' if @game_over
    'in_progress'
  end
end

