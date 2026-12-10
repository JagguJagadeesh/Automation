#!/usr/bin/env bash
# n8n Backup Script
# Usage: ./backup.sh [backup-name]
# Creates a timestamped backup of the n8n_data volume

set -euo pipefail

BACKUP_NAME="${1:-n8n-backup-$(date +%Y%m%d-%H%M%S)}"
export MSYS2_ARG_CONV_EXCL="*"
BACKUP_DIR="$(cygpath -m "$(pwd)")/backups"
VOLUME_NAME="n8n_data"

# Create backup directory
mkdir -p "$BACKUP_DIR"

echo "Creating backup: $BACKUP_NAME.tar.gz"
echo "Volume: $VOLUME_NAME"
echo "Output: $BACKUP_DIR/$BACKUP_NAME.tar.gz"

docker run --rm \
  -v "$VOLUME_NAME:/data" \
  -v "$BACKUP_DIR:/backup" \
  alpine \
  tar czf "/backup/$BACKUP_NAME.tar.gz" -C /data .

echo "Backup completed: $BACKUP_DIR/$BACKUP_NAME.tar.gz"

# Optional: Keep only last 7 backups
echo "Cleaning old backups (keeping last 7)..."
ls -1t "$BACKUP_DIR"/n8n-backup-*.tar.gz 2>/dev/null | tail -n +8 | xargs -r rm -f
echo "Done."