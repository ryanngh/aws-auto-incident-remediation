#!/usr/bin/env bash
# Edge-case / Failure-path test (Week 3):
# Tao file cau hinh nginx loi cu phap de 'systemctl restart nginx' that bai ->
# SSM Automation 'restart-service' chuyen sang nhanh onFailure (NotifyFailure),
# gui email [FAILED] qua SNS va luu log stderr len S3.
#
# Cach chay tren EC2 (qua SSM Session Manager):
#   bash test-scripts/simulate-nginx-config-error.sh apply     # tao loi va dung nginx
#   bash test-scripts/simulate-nginx-config-error.sh restore   # go bo file loi

set -euo pipefail

ACTION="${1:-apply}"
BAD_CONF="/etc/nginx/conf.d/bad-test.conf"

case "$ACTION" in
  apply)
    echo "=== [T0] Tao loi cu phap nginx (test nhanh onFailure) ==="
    echo "Timestamp (UTC): $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

    sudo tee "$BAD_CONF" >/dev/null <<'EOF'
# Intentional syntax error for Week 3 onFailure testing
this_is_not_a_valid_nginx_directive;
EOF

    echo "--- Kiem tra cu phap nginx -t (phai bao FAILED) ---"
    sudo nginx -t || true

    echo "--- Dung dich vu nginx de kich hoat alarm-nginx-down ---"
    sudo systemctl stop nginx
    sudo systemctl status nginx --no-pager || true
    echo "=== Cho alarm-nginx-down -> restart-service -> NotifyFailure ([FAILED]) ==="
    echo "Khi test xong, chay: bash $0 restore"
    ;;

  restore)
    echo "=== Go bo file loi cau hinh nginx ==="
    echo "Timestamp (UTC): $(date -u '+%Y-%m-%d %H:%M:%S UTC')"

    sudo rm -f "$BAD_CONF"
    sudo nginx -t

    echo "=== File loi da duoc go. Chay lai 'restart-service' hoac khoi dong nginx: ==="
    echo "    sudo systemctl restart nginx && sudo systemctl is-active nginx"
    ;;

  *)
    echo "Cach dung: $0 [apply|restore]" >&2
    exit 1
    ;;
esac
