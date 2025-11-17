#!/usr/bin/env ruby

require_relative 'config/environment'
require_relative 'app/mcp_server'

server = MCPServer.new

# MCP servers communicate via stdio using JSON-RPC 2.0
# Read from STDIN and write to STDOUT
STDIN.each_line do |line|
  line = line.strip
  next if line.empty?

  begin
    response = server.handle_request(line)
    puts JSON.generate(response)
    STDOUT.flush
  rescue => e
    error_response = {
      jsonrpc: "2.0",
      id: nil,
      error: {
        code: -32603,
        message: "Internal error",
        data: e.message
      }
    }
    puts JSON.generate(error_response)
    STDOUT.flush
  end
end


