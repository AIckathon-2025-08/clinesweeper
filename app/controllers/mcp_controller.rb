class McpController < ApplicationController

  # MCP uses JSON-RPC 2.0 protocol
  def handle
    request_data = JSON.parse(request.body.read)
    
    method = request_data['method']
    params = request_data['params'] || {}
    id = request_data['id']
    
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

  def handle_initialize(params)
    {
      protocolVersion: '2024-11-05',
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

