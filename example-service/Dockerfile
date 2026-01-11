FROM python:3.13-slim

WORKDIR /app

# Copy requirements and install dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy source code
COPY src/ ./src/

# Generate proto stubs
RUN python -m grpc_tools.protoc \
    -I./src \
    --python_out=./src \
    --grpc_python_out=./src \
    --pyi_out=./src \
    ./src/example.proto

# Expose gRPC port
EXPOSE 50052

# Run the server
CMD ["python", "-m", "src.server"]
