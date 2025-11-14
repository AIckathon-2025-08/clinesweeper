require 'json'

class MCPServer
  MCP_VERSION = "2024-11-05"

  def initialize
    @tools = {
      "add_numbers" => {
        "name" => "add_numbers",
        "description" => "Adds two numbers together",
        "inputSchema" => {
          "type" => "object",
          "properties" => {
            "a" => {
              "type" => "number",
              "description" => "The first number to add"
            },
            "b" => {
              "type" => "number",
              "description" => "The second number to add"
            }
          },
          "required" => ["a", "b"]
        }
      }
    }
  end

  def handle_request(request_json)
    request = JSON.parse(request_json)
    
    case request["method"]
    when "initialize"
      handle_initialize(request)
    when "tools/list"
      handle_tools_list(request)
    when "tools/call"
      handle_tools_call(request)
    else
      error_response(request["id"], -32601, "Method not found", request["method"])
    end
  rescue JSON::ParserError => e
    error_response(nil, -32700, "Parse error", e.message)
  rescue => e
    error_response(request&.dig("id"), -32603, "Internal error", e.message)
  end

  private

  def handle_initialize(request)
    {
      jsonrpc: "2.0",
      id: request["id"],
      result: {
        protocolVersion: MCP_VERSION,
        capabilities: {
          tools: {}
        },
        serverInfo: {
          name: "claudesweeper-mcp",
          version: "1.0.0"
        }
      }
    }
  end

  def handle_tools_list(request)
    {
      jsonrpc: "2.0",
      id: request["id"],
      result: {
        tools: @tools.values
      }
    }
  end

  def handle_tools_call(request)
    tool_name = request.dig("params", "name")
    arguments = request.dig("params", "arguments") || {}

    case tool_name
    when "add_numbers"
      a = arguments["a"]
      b = arguments["b"]
      
      if a.nil? || b.nil?
        return error_response(request["id"], -32602, "Invalid params", "Both 'a' and 'b' are required")
      end

      result = a.to_f + b.to_f
      
      {
        jsonrpc: "2.0",
        id: request["id"],
        result: {
          content: [
            {
              type: "text",
              text: result.to_s
            }
          ]
        }
      }
    else
      error_response(request["id"], -32601, "Tool not found", tool_name)
    end
  end

  def error_response(id, code, message, data = nil)
    response = {
      jsonrpc: "2.0",
      id: id,
      error: {
        code: code,
        message: message
      }
    }
    response[:error][:data] = data if data
    response
  end
end

