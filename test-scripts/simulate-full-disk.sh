#!/usr/bin/env bash
# Kich ban 2 (Full Disk): Tao file gia lap day o / len ~86% (chot an toan <= 92%)
# de kich hoat alarm-high-disk -> clean-disk
# Cach chay tren EC2 (qua SSM Session Manager):
#   bash test-scripts/simulate-full-disk.sh

set -e

TARGET_PERCENT=86
MAX_SAFE_PERCENT=92

# Tren Amazon Linux 2023, /tmp mac dinh la tmpfs (RAM) nen khong lam day o /.
# Neu /tmp la tmpfs thi tao file o /var/log/test-fill-disk.log (khop clean-disk.yaml).
if [ "$(df -T /tmp | awk 'NR==2 {print $2}')" = "tmpfs" ]; then
  TEST_FILE="/var/log/test-fill-disk.log"
else
  TEST_FILE="/tmp/disk-fill-test.bin"
fi

echo "=== [T0] Bat dau gia lap su co Full Disk ==="
echo "Timestamp (UTC): $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
df -h /

# Lay tong dung luong (MB), da dung (MB) va % hien tai cua phan vung /
TOTAL_MB=$(df -Pm / | awk 'NR==2 {print $2}')
USED_MB=$(df -Pm / | awk 'NR==2 {print $3}')
CURRENT_PCT=$(df -Pm / | awk 'NR==2 {print $5}' | tr -d '%')

if [ "$CURRENT_PCT" -ge "$TARGET_PERCENT" ]; then
  echo "[STOP] O / da dat ${CURRENT_PCT}% (>= ${TARGET_PERCENT}%). Khong tao them file."
  exit 0
fi

# Tinh so MB can them de dat ~86%
ADD_MB=$(( TOTAL_MB * TARGET_PERCENT / 100 - USED_MB ))
NEW_PCT=$(( (USED_MB + ADD_MB) * 100 / TOTAL_MB ))

# Chot an toan: khong de o dia vuot qua 92% (tranh treo OS / SSM Agent)
if [ "$ADD_MB" -le 0 ] || [ "$NEW_PCT" -gt "$MAX_SAFE_PERCENT" ]; then
  echo "[STOP] Vuot muc an toan ${MAX_SAFE_PERCENT}%. Huy tao file."
  exit 0
fi

echo "Tao file $TEST_FILE dung luong ${ADD_MB}MB (du kien ~${NEW_PCT}%)..."
sudo fallocate -l "${ADD_MB}M" "$TEST_FILE"

echo "--- Dung luong dia sau khi gia lap ---"
df -h /
echo "=== Hoan tat gia lap. Theo doi alarm-high-disk -> clean-disk ==="
echo "(Xoa thu cong neu can: sudo rm -f $TEST_FILE)"
