# Clinesweeper MCP

A Minesweeper game server that lets your Claude AI play Minesweeper via the Model Context Protocol (MCP).

## Purpose

This project allows Claude (or other MCP-compatible AI assistants) to play Minesweeper. The AI makes moves through the MCP interface, and you can watch the game progress in real-time on the web frontend.

## Running the Server

### Prerequisites

- Docker or Podman installed
- Port 3100 available

### Quick Start

1. Build and run the container:
   ```bash
   ./deploy.sh
   ```

2. The server will be available at `http://localhost:3100`

The `deploy.sh` script automatically detects whether you have Docker or Podman installed and uses the appropriate tool.

## MCP Configuration

To connect Claude to Clinesweeper, you need to configure the MCP server in your Claude client.

### For Cursor

Edit `~/.cursor/mcp.json` and add:

```json
{
  "mcpServers": {
    "clinesweeper": {
      "url": "http://localhost:3100/mcp",
      "transport": {
        "type": "streamable-http"
      }
    }
  }
}
```

### For Claude Desktop

**macOS:** Edit `~/Library/Application Support/Claude/claude_desktop_config.json`

**Windows:** Edit `%APPDATA%\Claude\claude_desktop_config.json`

Add the same configuration as above.

After updating the config, restart your Claude client to connect to the MCP server.

## How It Works

- **Backend**: Rails API server that implements the Minesweeper game logic and exposes it via MCP (JSON-RPC 2.0)
- **Frontend**: Real-time web interface that displays the current game state via WebSockets
- **Gameplay**: The AI assistant (Claude) plays the game by making moves through MCP tool calls. The frontend is **read-only** and only displays the current state—you watch, Claude plays!

The frontend updates in real-time as the AI makes moves, so you can follow along with the game as it progresses.

## Screenshots & Demo

- ![Live Minesweeper board](screenshot.png)
- Watch the gameplay demo on [Google Drive](https://drive.google.com/file/d/1T5Iul8kFiZzjgEhs-XKUMAr4rkudE8EQ/view?usp=sharing).
