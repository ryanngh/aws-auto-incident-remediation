#!/usr/bin/env bash
# Kich ban 1 (Dead Service): Dung dich vu nginx de kich hoat alarm-nginx-down -> restart-service
# Cach chay tren EC2 (qua SSM Session Manager):
#   bash test-scripts/simulate-dead-service.sh

set -e

echo "=== [T0] Bat dau gia lap su co Dead Service (nginx) ==="
echo "Timestamp (UTC): $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

echo "--- Dung dich vu nginx ---"
sudo systemctl stop nginx

echo "--- Trang thai nginx sau khi dung ---"
sudo systemctl status nginx --no-pager || true
echo "So tien trinh nginx hien tai: $(pgrep -c nginx || true)"
echo "=== Hoan tat gia lap. Theo doi alarm-nginx-down -> restart-service ==="
