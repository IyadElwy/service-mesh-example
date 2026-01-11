#!/bin/bash
#
# Build all Docker images for Dave project
#

set -e

echo "Building Dave Docker images (without cache)..."
echo ""

# Get the project root directory (one level up from k8s/)
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Build Dave application images
echo "Building rest-api..."
docker build --no-cache --target rest-api -t dave-rest-api:latest "$PROJECT_ROOT"

echo "Building grpc-server..."
docker build --no-cache --target grpc-server -t dave-grpc-server:latest "$PROJECT_ROOT"

echo "Building workers..."
docker build --no-cache --target workers -t dave-workers:latest "$PROJECT_ROOT"

# Build example service
echo "Building example-service..."
docker build --no-cache -t example-service:latest "$PROJECT_ROOT/example-service"

echo ""
echo "All images built successfully!"
echo ""
echo "Images:"
echo "  - dave-rest-api:latest"
echo "  - dave-grpc-server:latest"
echo "  - dave-workers:latest"
echo "  - example-service:latest"
