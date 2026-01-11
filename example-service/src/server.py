"""Simple example gRPC server with version support."""

import asyncio
import json
import logging
import os
import time
from concurrent import futures

import grpc
from grpc_reflection.v1alpha import reflection

# Import generated proto modules
# Add current directory to path for imports
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))

import example_pb2
import example_pb2_grpc

# Configure logging
logging.basicConfig(
    level=logging.INFO,
    format='%(asctime)s - %(name)s - %(levelname)s - %(message)s'
)
logger = logging.getLogger(__name__)


class ExampleServicer(example_pb2_grpc.ExampleServiceServicer):
    """Example gRPC servicer with version-based responses."""

    def __init__(self, version: str = 'v1') -> None:
        """Initialize servicer with version.

        Args:
            version: Service version (v1 or v2)
        """
        self.version = version
        logger.info('Initialized ExampleServicer with version: %s', version)

    async def GetData(
        self,
        request: example_pb2.DataRequest,
        context: grpc.aio.ServicerContext,
    ) -> example_pb2.DataResponse:
        """Handle GetData RPC request.

        Args:
            request: Data request with query
            context: gRPC context

        Returns:
            Data response with version-specific data
        """
        logger.info('GetData called with query: %s', request.query)

        # Generate version-specific response data
        if self.version == 'v1':
            response_data = {
                'message': f'Hello from {self.version}',
                'query': request.query,
                'id': 123,
            }
        else:  # v2
            response_data = {
                'message': f'Hello from {self.version}',
                'query': request.query,
                'id': 123,
                'features': ['feature1', 'feature2', 'enhanced_processing'],
                'extra_metadata': {
                    'timestamp': int(time.time()),
                    'service': 'example-service',
                },
            }

        # Convert to JSON string
        data_json = json.dumps(response_data)

        return example_pb2.DataResponse(
            version=self.version,
            data=data_json,
            timestamp=int(time.time()),
        )

    async def HealthCheck(
        self,
        request: example_pb2.HealthRequest,
        context: grpc.aio.ServicerContext,
    ) -> example_pb2.HealthResponse:
        """Handle HealthCheck RPC request.

        Args:
            request: Health check request
            context: gRPC context

        Returns:
            Health response with status and version
        """
        logger.info('HealthCheck called')

        return example_pb2.HealthResponse(
            status='healthy',
            version=self.version,
        )


async def serve() -> None:
    """Start the gRPC server."""
    # Get configuration from environment
    version = os.getenv('SERVICE_VERSION', 'v1')
    port = os.getenv('GRPC_PORT', '50052')
    host = os.getenv('GRPC_HOST', '0.0.0.0')

    logger.info('Starting Example gRPC Service')
    logger.info('Version: %s', version)
    logger.info('Port: %s', port)

    # Create server
    server = grpc.aio.server(
        futures.ThreadPoolExecutor(max_workers=10),
    )

    # Add servicer
    example_pb2_grpc.add_ExampleServiceServicer_to_server(
        ExampleServicer(version=version),
        server,
    )

    # Enable reflection for grpcurl support
    service_names = (
        example_pb2.DESCRIPTOR.services_by_name['ExampleService'].full_name,
        reflection.SERVICE_NAME,
    )
    reflection.enable_server_reflection(service_names, server)

    # Bind to port
    listen_addr = f'{host}:{port}'
    server.add_insecure_port(listen_addr)

    logger.info('Server listening on %s', listen_addr)
    await server.start()

    try:
        await server.wait_for_termination()
    except KeyboardInterrupt:
        logger.info('Shutting down server...')
        await server.stop(grace=5)


def main() -> None:
    """Entry point for the server."""
    asyncio.run(serve())


if __name__ == '__main__':
    main()
