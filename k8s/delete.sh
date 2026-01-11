#!/bin/bash
#
# Delete all Dave resources from Kubernetes
#

set -e

echo "Deleting Dave from Kubernetes..."
echo ""

read -p "Are you sure you want to delete all Dave resources? (yes/no): " -r
echo

if [[ ! $REPLY =~ ^[Yy][Ee][Ss]$ ]]; then
    echo "Cancelled."
    exit 1
fi

echo "Deleting namespaces (this will delete all resources)..."
kubectl delete namespace dave --ignore-not-found=true
kubectl delete namespace external-services --ignore-not-found=true

echo ""
echo "All resources deleted."
