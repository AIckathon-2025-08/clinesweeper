class McpController < ApplicationController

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
          name: 'add_numbers',
          description: 'Adds two numbers together',
          inputSchema: {
            type: 'object',
            properties: {
              a: {
                type: 'number',
                description: 'The first number to add'
              },
              b: {
                type: 'number',
                description: 'The second number to add'
              }
            },
            required: ['a', 'b']
          }
        }
      ]
    }
  end

  def handle_tools_call(params)
    tool_name = params['name']
    arguments = params['arguments'] || {}
    
    case tool_name
    when 'add_numbers'
      a = arguments['a']
      b = arguments['b']
      
      if a.nil? || b.nil?
        raise ArgumentError, 'Both "a" and "b" parameters are required'
      end
      
      result = a.to_f + b.to_f
      
      {
        content: [
          {
            type: 'text',
            text: result.to_s
          }
        ]
      }
    else
      raise ArgumentError, "Unknown tool: #{tool_name}"
    end
  end
end

