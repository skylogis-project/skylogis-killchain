#!/bin/bash
# ============================================================
# 하늘로지스 공격 시뮬레이션 — Kali 도구 일괄 설치
# ============================================================
# 사용법: sudo bash kali-setup.sh
# 대상: Kali Linux (Debian 기반)
# ============================================================

set -euo pipefail
echo "=============================================="
echo " SkyLogis Attack Lab — Kali Tool Setup"
echo " $(date '+%Y-%m-%d %H:%M:%S')"
echo "=============================================="

# ── 1. 시스템 패키지 ──────────────────────────────
echo ""
echo "[1/5] 시스템 패키지 설치..."
apt-get update -qq
apt-get install -y -qq \
  curl \
  ncat \
  swaks \
  mariadb-client \
  default-jdk \
  maven \
  python3-pip \
  python3-venv \
  hashcat \
  neo4j \
  bloodhound \
  smbclient \
  zip unzip \
  > /dev/null 2>&1
echo "  완료."

# ── 2. Python 가상환경 (Impacket 등) ─────────────
echo ""
echo "[2/5] Python 가상환경 + Impacket 설치..."
VENV_DIR="/opt/skylogis-attack-venv"
python3 -m venv "$VENV_DIR"
"$VENV_DIR/bin/pip" install --quiet impacket
echo "  Impacket: $VENV_DIR/bin/impacket-GetUserSPNs"

# ── 3. marshalsec (JNDI 참조 서버) ───────────────
echo ""
echo "[3/5] marshalsec 빌드..."
MARSHALSEC_DIR="/opt/marshalsec"
if [ ! -f "$MARSHALSEC_DIR/target/marshalsec-0.0.3-SNAPSHOT-all.jar" ]; then
  rm -rf "$MARSHALSEC_DIR"
  git clone --depth 1 https://github.com/mbechler/marshalsec.git "$MARSHALSEC_DIR"
  cd "$MARSHALSEC_DIR"
  mvn clean package -q -DskipTests
  echo "  빌드 완료: $MARSHALSEC_DIR/target/marshalsec-0.0.3-SNAPSHOT-all.jar"
else
  echo "  이미 빌드됨, 스킵."
fi

# ── 4. SharpHound · Mimikatz 다운로드 안내 ───────
echo ""
echo "[4/5] Windows 도구 다운로드 안내..."
TOOLS_DIR="$(cd "$(dirname "$0")" && pwd)/tools"
mkdir -p "$TOOLS_DIR"
cat <<'INFO'
  아래 도구는 수동 다운로드가 필요합니다 (GitHub Releases):

  ● SharpHound (BloodHound Collector)
    https://github.com/BloodHoundAD/SharpHound/releases
    → tools/SharpHound.exe  (SKY-PC01로 전송)

  ● Mimikatz
    https://github.com/gentilkiwi/mimikatz/releases
    → tools/mimikatz.exe    (SKY-PC01로 전송)

  ● Rubeus (선택 — Impacket 대안)
    https://github.com/GhostPack/Rubeus
    → tools/Rubeus.exe      (SKY-PC01에서 직접 실행)

  이 도구들은 Git에 커밋하지 않습니다 (.gitignore).
INFO

# ── 5. 디렉터리 권한 ─────────────────────────────
echo ""
echo "[5/5] 스크립트 실행 권한..."
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
find "$SCRIPT_DIR" -name '*.sh' -exec chmod +x {} \;
find "$SCRIPT_DIR" -name '*.py' -exec chmod +x {} \;
echo "  완료."

echo ""
echo "=============================================="
echo " 설치 완료!"
echo ""
echo " 다음 단계:"
echo "   1. cp common/targets.env.example common/targets.env"
echo "   2. targets.env 에 C2 EIP, Kali IP, 비밀번호 채우기"
echo "   3. SharpHound · Mimikatz 다운로드 → tools/"
echo "   4. 각 단계 README.md 확인"
echo "=============================================="
