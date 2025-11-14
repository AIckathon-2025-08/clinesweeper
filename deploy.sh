#!/bin/bash
set -e

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

# Check for Docker or Podman
if command -v podman &> /dev/null; then
    CONTAINER_CMD="podman"
elif command -v docker &> /dev/null; then
    CONTAINER_CMD="docker"
else
    echo -e "${RED}❌ Neither Docker nor Podman is installed or in PATH${NC}"
    echo -e "${BLUE}Please install Docker: https://docs.docker.com/get-docker/${NC}"
    echo -e "${BLUE}Or install Podman: https://podman.io/getting-started/installation${NC}"
    exit 1
fi

# Check if container runtime is working
if ! $CONTAINER_CMD info &> /dev/null; then
    echo -e "${RED}❌ ${CONTAINER_CMD} daemon is not running${NC}"
    if [ "$CONTAINER_CMD" = "docker" ]; then
        echo -e "${BLUE}Please start Docker Desktop or the Docker daemon${NC}"
    else
        echo -e "${BLUE}Please ensure Podman is properly configured${NC}"
    fi
    exit 1
fi

echo -e "${BLUE}🚀 Building Clinesweeper container image with ${CONTAINER_CMD}...${NC}"
$CONTAINER_CMD build -t clinesweeper .

echo -e "${GREEN}✅ Build complete!${NC}"
echo -e "${BLUE}🐳 Starting container on port 3100...${NC}"
echo -e "${BLUE}   (Press Ctrl+C to stop)${NC}"
echo ""

# Run the container in foreground
$CONTAINER_CMD run --rm -it \
  -p 3100:3000 \
  -e RAILS_ENV=production \
  -e RAILS_MASTER_KEY="${RAILS_MASTER_KEY:-$(cat config/master.key 2>/dev/null || echo '')}" \
  clinesweeper

