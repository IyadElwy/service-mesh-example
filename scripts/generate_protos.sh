#!/bin/bash

# Generate Python code from proto files

PROTO_DIR="src/grpc_server/protos"
OUTPUT_DIR="src/grpc_server/generated"

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Generate Python code
python3 -m grpc_tools.protoc \
    -I"$PROTO_DIR" \
    --python_out="$OUTPUT_DIR" \
    --grpc_python_out="$OUTPUT_DIR" \
    --pyi_out="$OUTPUT_DIR" \
    "$PROTO_DIR"/*.proto

# Fix imports in generated files (relative to absolute)
# This is needed because protoc generates relative imports
find "$OUTPUT_DIR" -name "*_pb2*.py" -exec sed -i 's/^import \([a-z_]*\)_pb2/from . import \1_pb2/' {} \; 2>/dev/null || true

echo "Proto generation complete!"
