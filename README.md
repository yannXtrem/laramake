# Laravel on Kubernetes - Documentation Technique

## 📋 Table des matières
1. [Architecture](#architecture)
2. [Prérequis techniques](#prérequis-techniques)
3. [Installation initiale](#installation-initiale)
4. [Structure du projet](#structure-du-projet)
5. [Configuration par projet](#configuration-par-projet)
6. [Procédures quotidiennes](#procédures-quotidiennes)
7. [Dépannage](#dépannage)
8. [Backup & Recovery](#backup--recovery)
9. [Sécurité](#sécurité)
10. [Performance & Scaling](#performance--scaling)
11. [CI/CD Pipeline](#cicd-pipeline)
12. [Checklists](#checklists)

---

## 🏗 Architecture

### Vue d'ensemble

```text
┌────────────────────────────────────────────┐
│              Client HTTP                   │
└────────────────────┬───────────────────────┘
                     │
                     ▼
┌────────────────────────────────────────────┐
│     Reverse Proxy Nginx (Serveur Hôte)     │
│          proxy_pass → NodePort             │
└────────────────────┬───────────────────────┘
                     │
                     ▼
┌─────────────────────────────────────────────┐
│             Minikube Cluster                │
│  ┌─────────────────────────────────────┐    │
│  │       Ingress Controller (Nginx)    │    │
│  └─────────────────┬───────────────────┘    │
│                    │                        │
│  ┌─────────────────▼───────────────────┐    │
│  │          Service (ClusterIP)        │    │
│  └─────────────────┬───────────────────┘    │
│                    │                        │
│  ┌─────────────────▼─────────────────────┐  │
│  │        Deployment (3 replicas)        │  │
│  │  ┌─────────┐ ┌─────────┐ ┌─────────┐  │  │
│  │  │ Laravel │ │ Laravel │ │ Laravel │  │  │
│  │  │  Pod 1  │ │  Pod 2  │ │  Pod 3  │  │  │
│  │  └────┬────┘ └────┬────┘ └────┬────┘  │  │
│  │       │           │           │       │  │
│  │  ┌────▼───────────▼───────────▼────┐  │  │
│  │  │    MySQL (Stateful)    Redis    │  │  │
│  │  └─────────────────────────────────┘  │  │
│  └───────────────────────────────────────┘  │
└─────────────────────────────────────────────┘
```

### Composants

| Composant     | Version | Rôle                     |
|---------------|---------|--------------------------|
| Minikube      | v1.32+  | Orchestration Kubernetes |
| Nginx Ingress | v1.8+   | Routeur HTTP interne     |
| PHP-FPM       | 8.2     | Exécution Laravel        |
| MySQL         | 8.0     | Base de données          |
| Redis         | 7.x     | Cache/Sessions/Queue     |
| Supervisor    | 4.x     | Gestion des processus    |

---

## 📦 Prérequis techniques

### Serveur hôte (minimum)

```yaml
CPU: 4 cores
RAM: 8 GB
Disk: 50 GB SSD
OS: Ubuntu 22.04 LTS / Debian 12
```

### Logiciels requis

```bash
# Versions minimales
Docker: 24.0+
Minikube: 1.32+
kubectl: 1.28+
Helm: 3.12+ (optionnel)
```

### Installation des prérequis

```bash
install-prerequisites.sh
```

---

## 📁 Structure du projet

```
laramake/
│
├── docker/
│   ├── Dockerfile              # Image multi-stage
│   ├── nginx.conf              # Configuration Nginx embarquée
│   └── supervisord.conf        # Gestionnaire processus
│
├── k8s/
│   ├── namespace.yaml          # Isolation projet
│   ├── configmap.yaml          # Variables non-sensibles
│   ├── secrets.yaml            # Variables sensibles
│   ├── pvc.yaml                # Volumes persistants
│   ├── mysql.yaml              # Base de données
│   ├── redis.yaml              # Cache/Queue
│   ├── deployment.yaml         # Application Laravel
│   ├── service.yaml            # Exposition interne
│   ├── ingress.yaml            # Routage HTTP
│   └── migration-job.yaml      # Migrations DB
│
├── scripts/
│   ├── build.sh                # Construction image
│   ├── deploy.sh               # Déploiement complet
│   ├── rollback.sh             # Rollback version
│   ├── backup.sh               # Sauvegarde données
│   └── .env.k8s                # Template variables
│
├── Makefile                    # Commandes simplifiées
└── README.md                   # Ce document
```

---

## ⚙️ Configuration par projet

### Étape 1 : Cloner le template

```bash
git clone git@github.com:yannXtrem/laramake.git nouveau-projet
cd nouveau-projet
```

### Étape 2 : Générer les secrets

```bash
# Générer APP_KEY Laravel
php artisan key:generate --show
# Copier la sortie (ex: base64:abc123def456...)

# Encoder les secrets pour Kubernetes
echo -n "base64:abc123def456..." | base64
echo -n "laravel_user" | base64
echo -n "MySecurePassword123!" | base64
```

### Étape 3 : Modifier les fichiers

#### `k8s/namespace.yaml`
```yaml
metadata:
  name: laravel-monprojet  # ← Changer
```

#### `k8s/configmap.yaml`
```yaml
data:
  APP_URL: https://monprojet.company.com  # ← Changer
  DB_DATABASE: monprojet                    # ← Changer
```

#### `k8s/secrets.yaml`
```yaml
data:
  APP_KEY: d2Vic2VjcmV0...     # ← Généré ci-dessus
  DB_USERNAME: bGFyYXZlbF91c2Vy # ← Encodé
  DB_PASSWORD: TXlTZWN1cmVQYXNzd29yZDEyMyE= # ← Encodé
```

#### `k8s/ingress.yaml`
```yaml
rules:
- host: monprojet.company.com  # ← Changer
```

### Étape 4 : Variables d'environnement

```bash
# scripts/.env.k8s
APP_NAME=monprojet
APP_URL=https://monprojet.company.com
DB_DATABASE=monprojet
INGRESS_HOST=monprojet.company.com
```

### Étape 5 : Déployer

```bash
make build
make deploy
```

---

## 🔧 Procédures quotidiennes

### Commandes Makefile

```bash
# Aide
make help

# Construire l'image Docker
make build

# Déployer l'application
make deploy

# Voir le statut
make status

# Voir les logs
make logs

# Ouvrir un shell dans un pod
make shell

# Exécuter les migrations
make migrate

# Redémarrer l'application
make restart

# Supprimer tout
make destroy
```

### Commandes kubectl utiles

```bash
# Lister les ressources
kubectl get all -n laravel-production
kubectl get pods -n laravel-production -w

# Logs détaillés
kubectl logs -f deployment/laravel-app -n laravel-production --tail=100

# Accès direct à MySQL
kubectl exec -it deployment/mysql -n laravel-production -- mysql -u root -p

# Port forwarding pour debug local
kubectl port-forward service/laravel-service -n laravel-production 8080:80
# Accès: http://localhost:8080

# Copier un fichier depuis un pod
kubectl cp laravel-production/laravel-app-xxx:/var/www/html/storage/logs/laravel.log ./laravel.log

# Mettre à jour l'image
kubectl set image deployment/laravel-app laravel-app=laravel-app:new-tag -n laravel-production
```

### Rollback

```bash
# Voir l'historique
kubectl rollout history deployment/laravel-app -n laravel-production

# Revenir à la version précédente
kubectl rollout undo deployment/laravel-app -n laravel-production

# Revenir à une version spécifique
kubectl rollout undo deployment/laravel-app --to-revision=2 -n laravel-production

# Voir le statut du rollback
kubectl rollout status deployment/laravel-app -n laravel-production
```

### Scaling

```bash
# Scale manuel
kubectl scale deployment/laravel-app --replicas=5 -n laravel-production

# Auto-scaling (si configuré)
kubectl autoscale deployment/laravel-app --cpu-percent=70 --min=2 --max=10 -n laravel-production
```

---

## 🚨 Dépannage

### Problème 1 : Pod ne démarre pas

```bash
# Voir les détails
kubectl describe pod <pod-name> -n laravel-production

# Causes fréquentes
# - Image non trouvée : rebuild avec make build
# - Secrets manquants : vérifier k8s/secrets.yaml
# - Resources insuffisantes : minikube stop && minikube start --cpus=4 --memory=8192
```

### Problème 2 : Base de données inaccessible

```bash
# Vérifier MySQL
kubectl logs deployment/mysql -n laravel-production

# Tester la connexion depuis un pod Laravel
kubectl exec -it deployment/laravel-app -n laravel-production -- php artisan tinker
>>> DB::connection()->getPdo();

# Redémarrer MySQL
kubectl rollout restart deployment/mysql -n laravel-production
```

### Problème 3 : Ingress ne route pas

```bash
# Vérifier Ingress Controller
kubectl get pods -n ingress-nginx

# Voir les règles Ingress
kubectl describe ingress laravel-ingress -n laravel-production

# Tester localement
curl -H "Host: laravel.example.com" http://$(minikube ip)
```

### Problème 4 : Minikube ne démarre pas

```bash
# Nettoyage complet
minikube delete
rm -rf ~/.minikube

# Redémarrer
minikube start --driver=docker --cpus=4 --memory=8192

# Vérifier
minikube status
minikube ip
```

### Logs essentiels

```bash
# Minikube
minikube logs --file=minikube.log

# Kubernetes events
kubectl get events -n laravel-production --sort-by='.lastTimestamp'

# Resource usage
kubectl top pods -n laravel-production
kubectl top nodes
```

---

## 💾 Backup & Recovery

### Backup base de données

```bash
#!/bin/bash
 scripts/backup.sh
```

### Restauration

```bash
# Restaurer MySQL
kubectl exec -i -n laravel-production deployment/mysql -- mysql < backup/mysql-dump.sql

# Restaurer storage
kubectl cp storage/. laravel-production/<pod-name>:/var/www/html/storage/

# Vider le cache
kubectl exec -n laravel-production deployment/laravel-app -- php artisan cache:clear
kubectl exec -n laravel-production deployment/laravel-app -- php artisan config:clear
```

### Backup automatique (Cron)

```yaml
# k8s/backup-cronjob.yaml
```

---

## 🔒 Sécurité

### Bonnes pratiques

```yaml
# 1. Secrets jamais en clair
kubectl get secrets -n laravel-production  # Vérifier base64

# 2. NetworkPolicy (isolation)
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: laravel-network-policy
spec:
  podSelector:
    matchLabels:
      app: laravel
  ingress:
  - from:
    - namespaceSelector:
        matchLabels:
          name: ingress-nginx
```

### Mise à jour des secrets

```bash
# 1. Modifier le secret
kubectl edit secret laravel-secrets -n laravel-production

# 2. Redémarrer les pods
kubectl rollout restart deployment/laravel-app -n laravel-production

# 3. Vérifier
kubectl exec deployment/laravel-app -n laravel-production -- env | grep APP_KEY
```

### Rotation des certificats TLS

```bash
# Générer nouveau certificat
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
  -keyout tls.key -out tls.crt \
  -subj "/CN=laravel.example.com"

# Mettre à jour le secret
kubectl delete secret laravel-tls -n laravel-production
kubectl create secret tls laravel-tls --key=tls.key --cert=tls.crt -n laravel-production
```

---

## 📊 Performance & Scaling

### Monitoring des ressources

```bash
# Dashboard Minikube
minikube dashboard

# Métriques en temps réel
kubectl top pods -n laravel-production
kubectl top nodes

# Resource Quotas
cat <<EOF | kubectl apply -f -
apiVersion: v1
kind: ResourceQuota
metadata:
  name: laravel-quota
  namespace: laravel-production
spec:
  hard:
    requests.cpu: "4"
    requests.memory: "4Gi"
    limits.cpu: "8"
    limits.memory: "8Gi"
EOF
```

### Optimisations recommandées

```yaml
# PHP-FPM pool tuning
pm.max_children = 50
pm.start_servers = 10
pm.min_spare_servers = 5
pm.max_spare_servers = 35
pm.max_requests = 500

# MySQL tuning (my.cnf)
innodb_buffer_pool_size = 1G
innodb_log_file_size = 256M
max_connections = 150
query_cache_size = 0
```

### HPA Configuration (Auto-scaling)

```yaml
# k8s/hpa.yaml
```

---

## 🔄 CI/CD Pipeline

### Exemple GitHub Actions

```yaml
# .github/workflows/deploy.yml
name: Deploy to Kubernetes

on:
  push:
    branches: [main]
  workflow_dispatch:

jobs:
  deploy:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v3
      
      - name: Build Docker image
        run: |
          docker build -f docker/Dockerfile -t laravel-app:${{ github.sha }} .
          
      - name: Deploy to Minikube
        run: |
          make build
          make deploy
```

### Pipeline manuel

```bash
# 1. Tagger la version
git tag v1.2.3
git push --tags

# 2. Build avec tag
APP_NAME=monprojet IMAGE_TAG=v1.2.3 make build

# 3. Déployer
make deploy

# 4. Vérifier
make status
```

---

## ✅ Checklists

### Avant déploiement

- [ ] Tous les secrets sont générés et encodés
- [ ] APP_KEY est valide (base64:xxxx)
- [ ] Les URLs dans configmap correspondent à l'environnement
- [ ] Les PVC ont assez d'espace (kubectl get pvc)
- [ ] Minikube a assez de ressources (minikube status)
- [ ] Les images Docker sont construites (make build)
- [ ] Les migrations sont testées en local

### Après déploiement

- [ ] kubectl get pods -n laravel-production (tous Running)
- [ ] kubectl get ingress -n laravel-production (Address non vide)
- [ ] curl -I https://laravel.example.com (HTTP 200)
- [ ] php artisan tinker (DB accessible)
- [ ] Logs sans erreur (make logs)
- [ ] Backup effectué

### Monitoring quotidien

- [ ] kubectl top pods (CPU/Memory normaux)
- [ ] Logs d'erreur (kubectl logs --tail=50)
- [ ] Espace disque (kubectl get pv,pvc)
- [ ] Certificats TLS (expiration < 30 jours)
- [ ] Backups récents

### Urgence (runbook)

| Symptôme                 | Action                                  | Délai  |
|--------------------------|-----------------------------------------|--------|
| Pods en CrashLoopBackOff | `kubectl logs <pod>` puis rollback      | 5 min  |
| Site inaccessible        | `minikube tunnel`, vérifier ingress     | 2 min  |
| Base de données lente    | `kubectl exec` MySQL, OPTIMIZE TABLES   | 10 min |
| Disque plein             | `kubectl get pv`, nettoyer logs anciens | 15 min |

---

## 📞 Contacts & Support

| Rôle         | Responsabilité            | Contact              |
|--------------|---------------------------|----------------------|
| DevOps Lead  | Infrastructure Kubernetes | devops@company.com   |
| Backend Lead | Application Laravel       | backend@company.com  |
| DBA          | Base de données           | dba@company.com      |
| Security     | Certificats, Secrets      | security@company.com |

---

## 📚 Annexes

### Variables d'environnement complètes

```bash
# Toutes les variables disponibles
APP_ENV=production
APP_DEBUG=false
APP_URL=https://laravel.example.com
APP_KEY=base64:xxxx

DB_CONNECTION=mysql
DB_HOST=mysql-service
DB_PORT=3306
DB_DATABASE=laravel
DB_USERNAME=laravel_user
DB_PASSWORD=xxx

REDIS_HOST=redis-service
REDIS_PORT=6379
REDIS_PASSWORD=xxx

CACHE_DRIVER=redis
SESSION_DRIVER=redis
QUEUE_CONNECTION=redis
```

### Commandes utiles (aide-mémoire)

```bash
# Kubernetes
kubectl get pods -n laravel-production -w
kubectl logs -f deployment/laravel-app -n laravel-production
kubectl exec -it deployment/laravel-app -n laravel-production -- bash
kubectl port-forward service/laravel-service 8080:80 -n laravel-production

# Minikube
minikube status
minikube ip
minikube dashboard
minikube tunnel
minikube ssh

# Docker
docker images | grep laravel
docker system prune -a

# Laravel (dans le pod)
php artisan cache:clear
php artisan config:clear
php artisan route:clear
php artisan view:clear
php artisan queue:restart
```

---

**Document version:** 1.0  
**Dernière mise à jour:** $(date +%Y-%m-%d)  
**Mainteneur:** @yannXtrem  
**Validé par:** @yannXtrem