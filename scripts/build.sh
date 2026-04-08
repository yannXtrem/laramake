#!/bin/bash
# scripts/build.sh

set -e

APP_NAME=${1:-laravel-app}
IMAGE_TAG=${2:-latest}

echo "🔨 Building Docker image..."
docker build -f docker/Dockerfile -t ${APP_NAME}:${IMAGE_TAG} .

echo "📦 Loading image into Minikube..."
minikube image load ${APP_NAME}:${IMAGE_TAG}

echo "✅ Image built and loaded successfully"