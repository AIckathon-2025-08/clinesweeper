class McpController < ApplicationController
  # Skip CSRF verification for MCP endpoint (external API)
  skip_before_action :verify_authenticity_token

  # Global game state (single game at a time, no persistence)
  @@current_game = nil

  # Class method to access current game from other controllers
  def self.current_game
    @@current_game
  end

  # MCP uses JSON-RPC 2.0 protocol
  def handle
    # Handle GET requests (for SSE/health check)
    if request.get?
      render json: { status: 'ok' }, status: :ok
      return
    end

    request_data = JSON.parse(request.body.read)
    
    method = request_data['method']
    params = request_data['params'] || {}
    id = request_data['id']
    
    # Handle notifications (no id field, no response needed)
    # In JSON-RPC 2.0, notifications don't have an id field
    if method.start_with?('notifications/')
      handle_notification(method, params)
      head :ok
      return
    end
    
    result = case method
    when 'initialize'
      handle_initialize(params)
    when 'tools/list'
      handle_tools_list
    when 'tools/call'
      handle_tools_call(params)
    else
      render json: {
        jsonrpc: '2.0',
        id: id,
        error: { code: -32601, message: "Method not found: #{method}" }
      }, status: :not_found
      return
    end
    
    response_data = {
      jsonrpc: '2.0',
      id: id,
      result: result
    }
    
    render json: response_data
  rescue JSON::ParserError => e
    render json: {
      jsonrpc: '2.0',
      id: nil,
      error: { code: -32700, message: 'Parse error', data: e.message }
    }, status: :bad_request
  rescue StandardError => e
    render json: {
      jsonrpc: '2.0',
      id: id,
      error: { code: -32603, message: 'Internal error', data: e.message }
    }, status: :internal_server_error
  end

  private

  def handle_notification(method, params)
    case method
    when 'notifications/initialized'
      # Client has finished initialization, no response needed
      # This is just an acknowledgment
    else
      # Unknown notification, but we still return 200 OK
    end
  end

  def handle_initialize(params)
    # Use the protocol version from client params, or default to latest
    client_protocol_version = params['protocolVersion'] || '2025-06-18'
    
    {
      protocolVersion: client_protocol_version,
      # ^ I'm not great at MCP but I think this ain't a great idea.
      # For an AIcathon this will have to do though.
      capabilities: {
        tools: {}
      },
      serverInfo: {
        name: 'claudesweeper-mcp',
        version: '1.0.0'
      }
    }
  end

  def handle_tools_list
    {
      tools: [
        {
          name: 'start_game',
          description: 'Start a new Minesweeper game. Returns the initial game field and state.',
          inputSchema: {
            type: 'object',
            properties: {
              name: {
                type: 'string',
                description: 'Game name (currently only "minesweeper" is supported)',
                enum: ['minesweeper']
              },
              width: {
                type: 'integer',
                description: 'Width of the game field (number of columns)',
                minimum: 1
              },
              height: {
                type: 'integer',
                description: 'Height of the game field (number of rows, max 26 for A-Z)',
                minimum: 1,
                maximum: 26
              },
              mines: {
                type: 'integer',
                description: 'Number of mines to place on the field',
                minimum: 1
              }
            },
            required: ['name', 'width', 'height', 'mines']
          }
        },
        {
          name: 'make_move',
          description: 'Make a move in the current Minesweeper game. Actions: "reveal" to open a cell, "mark" to place a mine marker (!), "question" to place a question marker (?), "unmark" to remove a marker. Returns the updated game field and state.',
          inputSchema: {
            type: 'object',
            properties: {
              row: {
                type: 'string',
                description: 'Row coordinate (A-Z, case insensitive)'
              },
              col: {
                type: 'integer',
                description: 'Column coordinate (0-based)'
              },
              action: {
                type: 'string',
                description: 'Action to perform',
                enum: ['reveal', 'mark', 'question', 'unmark']
              }
            },
            required: ['row', 'col', 'action']
          }
        }
      ]
    }
  end

  def handle_tools_call(params)
    tool_name = params['name']
    arguments = params['arguments'] || {}
    
    case tool_name
    when 'start_game'
      handle_start_game(arguments)
    when 'make_move'
      handle_make_move(arguments)
    else
      raise ArgumentError, "Unknown tool: #{tool_name}"
    end
  end

  def handle_start_game(arguments)
    name = arguments['name']
    width = arguments['width']&.to_i
    height = arguments['height']&.to_i
    mines = arguments['mines']&.to_i
    
    if name != 'minesweeper'
      raise ArgumentError, 'Only "minesweeper" game is currently supported'
    end
    
    if width.nil? || width < 1
      raise ArgumentError, 'Width must be a positive integer'
    end
    
    if height.nil? || height < 1 || height > 26
      raise ArgumentError, 'Height must be between 1 and 26 (A-Z)'
    end
    
    if mines.nil? || mines < 1
      raise ArgumentError, 'Mines count must be a positive integer'
    end
    
    if mines >= width * height
      raise ArgumentError, 'Too many mines for the field size'
    end
    
    # Start new game (replaces any existing game)
    @@current_game = MinesweeperGame.new(width, height, mines)
    
    # Broadcast game state update via ActionCable
    broadcast_game_update
    
    {
      content: [
        {
          type: 'text',
          text: "Game started!\n\n#{@@current_game.render_field}\n\n#{format_game_state(@@current_game.game_state_info)}"
        }
      ]
    }
  rescue ArgumentError => e
    {
      content: [
        {
          type: 'text',
          text: "Error: #{e.message}"
        }
      ],
      isError: true
    }
  end

  def handle_make_move(arguments)
    if @@current_game.nil?
      return {
        content: [
          {
            type: 'text',
            text: 'Error: No game in progress. Please start a new game first using start_game.'
          }
        ],
        isError: true
      }
    end
    
    row_str = arguments['row']&.to_s&.upcase
    col = arguments['col']&.to_i
    action = arguments['action']&.to_s
    
    if row_str.nil? || row_str.empty?
      raise ArgumentError, 'Row must be a letter (A-Z)'
    end
    
    if row_str.length != 1 || row_str < 'A' || row_str > 'Z'
      raise ArgumentError, 'Row must be a single letter from A to Z'
    end
    
    row = row_str.ord - 'A'.ord
    
    if col.nil? || col < 0
      raise ArgumentError, 'Column must be a non-negative integer'
    end
    
    if action.nil? || !['reveal', 'mark', 'question', 'unmark'].include?(action)
      raise ArgumentError, 'Action must be one of: reveal, mark, question, unmark'
    end
    
    result = @@current_game.make_move(row, col, action)
    
    if result[:error]
      return {
        content: [
          {
            type: 'text',
            text: "Error: #{result[:error]}"
          }
        ],
        isError: true
      }
    end
    
    # Log the game field state for debugging
    field_output = "#{result[:field]}\n\n#{format_game_state(result[:state])}"
    Rails.logger.info "Minesweeper move: #{action} at #{row_str}#{col}\n#{field_output}"
    
    # Broadcast game state update via ActionCable
    broadcast_game_update
    
    {
      content: [
        {
          type: 'text',
          text: field_output
        }
      ]
    }
  rescue ArgumentError => e
    {
      content: [
        {
          type: 'text',
          text: "Error: #{e.message}"
        }
      ],
      isError: true
    }
  end

  def format_game_state(state_info)
    lines = [
      "Markers placed: #{state_info[:markers_placed]}/#{state_info[:total_mines]}",
      "Status: #{state_info[:game_status]}"
    ]
    
    if state_info[:message]
      lines << state_info[:message]
    end
    
    lines.join("\n")
  end

  def broadcast_game_update
    return unless @@current_game
    
    ActionCable.server.broadcast('minesweeper_game', {
      field: @@current_game.render_field,
      state: @@current_game.game_state_info
    })
  end
end

