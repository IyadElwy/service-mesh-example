#!/bin/bash
#
# Deploy Dave to Kubernetes
#

set -e

echo "Deploying Dave to Kubernetes..."
echo ""

# Get the directory where this script is located
K8S_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Create namespaces
echo "Creating namespaces..."
kubectl apply -f "$K8S_DIR/namespace.yaml"

echo ""
echo "Deploying Dave services..."

# Deploy Dave infrastructure
echo "- Deploying ConfigMap..."
kubectl apply -f "$K8S_DIR/dave/configmap.yaml"

echo "- Deploying Secret..."
kubectl apply -f "$K8S_DIR/dave/secret.yaml"

echo "- Deploying Redis..."
kubectl apply -f "$K8S_DIR/dave/redis.yaml"

echo "- Deploying RabbitMQ..."
kubectl apply -f "$K8S_DIR/dave/rabbitmq.yaml"

# Wait for stateful services to be ready
echo ""
echo "Waiting for Redis and RabbitMQ to be ready..."
kubectl wait --for=condition=ready pod -l app=redis -n dave --timeout=120s || true
kubectl wait --for=condition=ready pod -l app=rabbitmq -n dave --timeout=120s || true

# Deploy Dave applications
echo ""
echo "- Deploying REST API..."
kubectl apply -f "$K8S_DIR/dave/rest-api.yaml"

echo "- Deploying gRPC Server..."
kubectl apply -f "$K8S_DIR/dave/grpc-server.yaml"

echo "- Deploying Workers..."
kubectl apply -f "$K8S_DIR/dave/workers.yaml"

echo ""
echo "Deploying external services..."

echo "- Deploying example-service v1..."
kubectl apply -f "$K8S_DIR/external-services/example-service-v1.yaml"

echo "- Deploying example-service v2..."
kubectl apply -f "$K8S_DIR/external-services/example-service-v2.yaml"

echo ""
echo "Deployment complete!"
echo ""
echo "Check status with:"
echo "  kubectl get pods -n dave"
echo "  kubectl get pods -n external-services"
echo ""
echo "Get services with:"
echo "  kubectl get svc -n dave"
