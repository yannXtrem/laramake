#!/bin/bash
# scripts/deploy.sh

set -e

NAMESPACE="laravel-production"
APP_NAME=${1:-laravel-app}

echo "🚀 Deploying Laravel application to Kubernetes..."

# Création du namespace
kubectl create namespace ${NAMESPACE} --dry-run=client -o yaml | kubectl apply -f -

# Application des configurations
echo "📝 Applying ConfigMap and Secrets..."
kubectl apply -f k8s/configmap.yaml
kubectl apply -f k8s/secrets.yaml

# Stockage
echo "💾 Applying Persistent Volume Claims..."
kubectl apply -f k8s/pvc.yaml

# Base de données
echo "🐬 Deploying MySQL..."
kubectl apply -f k8s/mysql.yaml

# Redis
echo "📡 Deploying Redis..."
kubectl apply -f k8s/redis.yaml

# Attente MySQL
echo "⏳ Waiting for MySQL to be ready..."
kubectl wait --for=condition=ready pod -l app=mysql -n ${NAMESPACE} --timeout=180s

# Application Laravel
echo "🎯 Deploying Laravel application..."
kubectl apply -f k8s/deployment.yaml
kubectl apply -f k8s/service.yaml

# Attente du déploiement
echo "⏳ Waiting for Laravel deployment..."
kubectl wait --for=condition=available deployment/laravel-app -n ${NAMESPACE} --timeout=180s

# Migration
echo "🔄 Running database migrations..."
kubectl delete job/laravel-migrate -n ${NAMESPACE} --ignore-not-found
kubectl apply -f k8s/migration-job.yaml

# Ingress
echo "🌐 Applying Ingress..."
kubectl apply -f k8s/ingress.yaml

# Affichage du statut
echo ""
echo "📊 Deployment Status:"
kubectl get all -n ${NAMESPACE}
kubectl get ingress -n ${NAMESPACE}

echo ""
echo "✅ Deployment complete!"
echo "📍 Service URL: http://laravel.example.com"
echo "🔧 Minikube tunnel: minikube tunnel"