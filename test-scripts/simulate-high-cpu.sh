#!/usr/bin/env bash
# Kich ban 3 (High CPU): Tao tai CPU > 80% trong 240 giay (4 phut)
# de kich hoat alarm-high-cpu (2/2 phut) -> reboot-ec2
# Cach chay tren EC2 (qua SSM Session Manager):
#   bash test-scripts/simulate-high-cpu.sh [DURATION_SECONDS]

set -e

DURATION="${1:-240}"
CPU_CORES=$(nproc)

echo "=== [T0] Bat dau gia lap su co High CPU (${CPU_CORES} vCPU trong ${DURATION}s) ==="
echo "Timestamp (UTC): $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

if command -v stress-ng >/dev/null 2>&1; then
  echo "Su dung stress-ng --cpu ${CPU_CORES} --timeout ${DURATION}s..."
  stress-ng --cpu "$CPU_CORES" --timeout "${DURATION}s"
else
  echo "Chua cai stress-ng -> dung fallback 'yes > /dev/null &' (${CPU_CORES} tien trinh trong ${DURATION}s)..."
  PIDS=""
  cleanup() {
    if [ -n "$PIDS" ]; then
      kill $PIDS 2>/dev/null || true
    fi
    echo "Da dung cac tien trinh gia lap CPU."
  }
  trap cleanup EXIT INT TERM

  for _ in $(seq 1 "$CPU_CORES"); do
    yes > /dev/null &
    PIDS="$PIDS $!"
  done

  echo "Dang tao tai CPU (PIDs:${PIDS}). Cho ${DURATION} giay hoac cho EC2 tu reboot..."
  sleep "$DURATION"
fi

echo "=== Ket thuc gia lap High CPU ($(date -u '+%Y-%m-%d %H:%M:%S UTC')) ==="
