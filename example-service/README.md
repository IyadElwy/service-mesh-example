# Example gRPC Service

A simple example gRPC service that demonstrates version-based responses (v1/v2).

## Features

- **Version Support**: Returns different response data based on `SERVICE_VERSION` environment variable
- **Health Check**: Built-in health check endpoint
- **gRPC Reflection**: Supports grpcurl and other reflection-based tools

## API

### GetData

Request data with version-specific responses.

**Request:**
```protobuf
message DataRequest {
  string query = 1;
}
```

**Response:**
```protobuf
message DataResponse {
  string version = 1;
  string data = 2;  // JSON-serialized data
  int64 timestamp = 3;
}
```

**Version Differences:**
- **v1**: Returns basic data `{"message": "Hello from v1", "query": "...", "id": 123}`
- **v2**: Returns enhanced data with additional fields and metadata

### HealthCheck

Check service health and version.

**Request:**
```protobuf
message HealthRequest {}
```

**Response:**
```protobuf
message HealthResponse {
  string status = 1;
  string version = 2;
}
```

## Running Locally

### Build and Run with Docker

```bash
# Build image
docker build -t example-service:latest .

# Run v1
docker run -p 50052:50052 -e SERVICE_VERSION=v1 example-service:latest

# Run v2
docker run -p 50053:50052 -e SERVICE_VERSION=v2 example-service:latest
```

### Run with Python

```bash
# Install dependencies
pip install -r requirements.txt

# Generate proto stubs
python -m grpc_tools.protoc \
    -I./src \
    --python_out=./src \
    --grpc_python_out=./src \
    --pyi_out=./src \
    ./src/example.proto

# Run server
SERVICE_VERSION=v1 python -m src.server
```

## Testing with grpcurl

```bash
# List services
grpcurl -plaintext localhost:50052 list

# Health check
grpcurl -plaintext localhost:50052 example.ExampleService/HealthCheck

# Get data
grpcurl -plaintext -d '{"query": "test"}' localhost:50052 example.ExampleService/GetData
```

## Environment Variables

- `SERVICE_VERSION`: Version identifier (default: "v1")
- `GRPC_PORT`: Port to listen on (default: "50052")
- `GRPC_HOST`: Host to bind to (default: "0.0.0.0")

## Kubernetes Deployment

See `../k8s/external-services/` for Kubernetes manifests that deploy both v1 and v2 versions.
