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
echo "[1/4] 시스템 패키지 설치..."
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

# ── 2. rogue-jndi (LDAP + HTTP 통합 JNDI 서버) ──
echo ""
echo "[2/4] rogue-jndi 빌드..."
ROGUEJNDI_DIR="/opt/rogue-jndi"
if [ ! -f "$ROGUEJNDI_DIR/target/RogueJndi-1.1.jar" ]; then
  rm -rf "$ROGUEJNDI_DIR"
  git clone --depth 1 https://github.com/veracode-research/rogue-jndi.git "$ROGUEJNDI_DIR"
  cd "$ROGUEJNDI_DIR"
  mvn clean package -q -DskipTests
  echo "  빌드 완료: $ROGUEJNDI_DIR/target/RogueJndi-1.1.jar"
else
  echo "  이미 빌드됨, 스킵."
fi

# ── 3. SharpHound · Mimikatz 다운로드 안내 ───────
echo ""
echo "[3/4] Windows 도구 다운로드 안내..."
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

  이 도구들은 Git에 커밋하지 않습니다 (.gitignore).
INFO

# ── 4. 디렉터리 권한 ─────────────────────────────
echo ""
echo "[4/4] 스크립트 실행 권한..."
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
