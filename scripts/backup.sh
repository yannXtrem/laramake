#!/bin/bash
# scripts/backup.sh

BACKUP_DIR="/backups/laravel-$(date +%Y%m%d-%H%M%S)"
mkdir -p $BACKUP_DIR

# Backup MySQL
kubectl exec -n laravel-production deployment/mysql -- \
  mysqldump --all-databases --single-transaction --routines --triggers \
  > $BACKUP_DIR/mysql-dump.sql

# Backup Redis (optionnel)
kubectl exec -n laravel-production deployment/redis -- \
  redis-cli SAVE

# Backup storage (fichiers uploadés)
kubectl cp laravel-production/$(kubectl get pod -n laravel-production -l app=laravel -o jsonpath='{.items[0].metadata.name}'):/var/www/html/storage $BACKUP_DIR/storage

# Compresser
tar -czf $BACKUP_DIR.tar.gz $BACKUP_DIR/
rm -rf $BACKUP_DIR

echo "Backup saved to: $BACKUP_DIR.tar.gz"