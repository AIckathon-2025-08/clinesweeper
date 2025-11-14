# Claudesweeper MCP Server

A simple Model Context Protocol (MCP) server built with Ruby on Rails that provides a tool to add two numbers.

## Setup

1. Install dependencies:
```bash
bundle install
```

2. Start the Rails server:
```bash
rails server
```

The server will run on `http://localhost:3000` by default.

## MCP Endpoint

The MCP server is available at: `POST /mcp`

## Usage

The server implements the MCP protocol using JSON-RPC 2.0. Here are the available methods:

### 1. Initialize

Initialize the MCP connection:

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc": "2.0",
    "id": 1,
    "method": "initialize",
    "params": {}
  }'
```

### 2. List Tools

Get a list of available tools:

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc": "2.0",
    "id": 2,
    "method": "tools/list",
    "params": {}
  }'
```

### 3. Call Tool (add_numbers)

Add two numbers:

```bash
curl -X POST http://localhost:3000/mcp \
  -H "Content-Type: application/json" \
  -d '{
    "jsonrpc": "2.0",
    "id": 3,
    "method": "tools/call",
    "params": {
      "name": "add_numbers",
      "arguments": {
        "a": 5,
        "b": 10
      }
    }
  }'
```

Expected response:
```json
{
  "jsonrpc": "2.0",
  "id": 3,
  "result": {
    "content": [
      {
        "type": "text",
        "text": "15.0"
      }
    ]
  }
}
```

## Available Tools

### add_numbers

Adds two numbers together.

**Parameters:**
- `a` (number, required): The first number to add
- `b` (number, required): The second number to add

**Returns:**
- A text content object containing the sum of the two numbers

## Ruby Version

This project uses Ruby 3.4.3 (as specified in `.ruby-version`).
