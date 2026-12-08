# 5단계 킬체인 — Kali 공격 준비

> **담당:** R-ATK · **코드:** `attack/` · **근거:** `killchain-overview.md`, `safety-checklist.md` · **상태:** 준비 완료, 미실행 (기준일 2026-12-07)
> 이 디렉터리는 Kali에서 사용할 공격 도구·스크립트·체크리스트를 단계별로 정리한 것이다.
> 각 단계 폴더의 **`RUNBOOK.md`**가 실행 가이드다 — 어디서, 뭘 치고, 뭘 확인할지 순서대로 정리되어 있다.
> 스크립트는 준비용(C2 세팅, ZIP 빌드 등)만 남기고, 공격 행위는 셸에서 직접 수행한다.
> 비밀번호는 `../00-ssot/accounts-registry.md`를 참조한다 — 스크립트에 직접 쓰지 않는다.
> `.zip`, `.SKYLOCK` 등 모사 산출물은 Git에 커밋하지 않는다 (`.gitignore`).

---

## 0. Kali 초기 설정

```bash
# 1. 레포 클론 (Kali에서)
git clone <REPO_URL> ~/skylogis-docs
cd ~/skylogis-docs/attack

# 2. 도구 설치
sudo bash kali-setup.sh

# 3. 환경변수 설정
cp common/targets.env.example common/targets.env
nano common/targets.env
#   → C2_EC2_EIP, KALI_IP, SSH 키 경로 채우기
#   → 비밀번호는 accounts-registry.md 참조하여 채우기

# 4. Windows 도구 다운로드 → tools/
#   SharpHound.exe  (GitHub BloodHound releases)
#   mimikatz.exe    (GitHub gentilkiwi releases)
#   Rubeus.exe      (선택)
```

## 1. 대상 IP 요약

| 자산 | IP | 역할 | 사용 단계 |
| --- | --- | --- | --- |
| `skylogis-alb` | `skylogis.co` (443) | ALB → 웹 EC2 | 1 |
| `skylogis-web-ec2` | `10.30.20.10` | 배송 포털 (Log4j 2.14.1) | 1, 2(메일), 4(파일교체) |
| `skylogis-c2-ec2` | `10.30.10.20` + EIP | C2 릴레이 (SSH 리버스 터널) | 1 |
| `SKY-DC01` | `10.20.30.10` | AD DS, hMailServer | 2(SMTP), 3(AD), 5(유출·로그삭제) |
| `SKY-FS01` | `10.20.30.40` | Samba 파일 공유 (Finance, Downloads) | 4(결산 오염), 5(랜섬 모사) |
| `SKY-DB01` | `10.20.30.20` | MariaDB `skylogis_db` | 1(DB조회), 5(덤프) |
| `SKY-PC01` | `10.20.20.10` | 업무 PC (WinRAR 6.22, Sysmon) | 2(피싱), 3(AD공격), 5(랜섬·안티포렌식) |
| `SKY-FW01` | `10.20.x.1` | pfSense + Suricata | 경계 로그 |
| Kali | 공인 IP (실습 시) | 공격자 | 전 단계 |

## 2. 단계별 도구·스크립트 요약

### 2.1 — 1단계: Log4Shell → DB 정보 수집

| 항목 | 내용 |
| --- | --- |
| **ATT&CK** | T1190, T1059.004, T1552.001, T1078, T1213 |
| **경로** | Kali → ALB 443 → 웹 EC2 → (C2 터널) → Kali 리스너 |
| **추가 경로** | 웹 EC2 셸 → WireGuard → `SKY-DB01:3306` |

**Kali 도구:**

| 도구 | 용도 | 설치 |
| --- | --- | --- |
| `ssh` | C2 EC2 리버스 터널 | 기본 |
| `marshalsec` | JNDI LDAP 참조 서버 | `kali-setup.sh` 빌드 |
| `python3 -m http.server` | 익스플로잇 클래스 호스팅 | 기본 |
| `ncat` | 리버스셸 리스너 | 기본 |
| `curl` | JNDI 페이로드 전송 | 기본 |
| `mysql` (mariadb-client) | DB 열거 (셸에서) | `kali-setup.sh` |

**스크립트:**

| 파일 | 용도 | 실행 위치 |
| --- | --- | --- |
| `01-ssh-tunnel-and-servers.sh` | SSH 터널 + LDAP + HTTP + 리스너 (tmux 4창) | Kali |
| `02-send-jndi-payload.sh` | `X-Api-Version` JNDI 헤더 전송 | Kali |
| `03-db-enum-webapp-user.sql` | DB 테이블 열거·직원 조회·접근 한계 확인 | 웹 EC2 셸 |
| `ReverseShell.java` | JNDI 콜백 리버스셸 클래스 | Kali (컴파일) |

**실행 순서:**
1. `bash 01-ssh-tunnel-and-servers.sh` → tmux 4창 기동 확인
2. `bash 02-send-jndi-payload.sh` → 셸 연결 확인 (tmux:listener)
3. 셸에서: `id; hostname; ip a` (A1-04)
4. 셸에서: `cat /etc/skylogis/application.properties` → `webapp_user` 획득 (A1-05)
5. 셸에서: `mysql -h 10.20.30.20 -u webapp_user -p skylogis_db` (A1-06~09)
   비밀번호: `<accounts-registry.md §3: webapp_user>`

---

### 2.2 — 2단계: 피싱 · WinRAR CVE-2023-38831

| 항목 | 내용 |
| --- | --- |
| **ATT&CK** | T1566.001, T1204.002, T1203, T1036.007, T1059 |
| **경로** | Kali(빌드) → 웹 EC2(메일발송) → hMailServer → SKY-PC01 → Kali(C2) |

**Kali 도구:**

| 도구 | 용도 | 설치 |
| --- | --- | --- |
| `python3` | CVE-2023-38831 ZIP 빌더 | 기본 |
| `swaks` | SMTP 메일 발송 (웹 EC2에서 실행) | `kali-setup.sh` |
| `ncat` | C2 리스너 (PC → Kali 직접) | 기본 |

**스크립트:**

| 파일 | 용도 | 실행 위치 |
| --- | --- | --- |
| `01-build-cve-2023-38831.py` | 모사 ZIP 생성 (미끼 PDF + 무해 페이로드) | Kali |
| `payload.bat` | 실행 표식 + 리버스셸 (빌드 시 IP 치환) | (ZIP 내부) |
| `02-c2-listener.sh` | 리버스셸 수신 | Kali |
| `03-swaks-send-phishing.sh` | swaks 메일 발송 명령 생성 | 웹 EC2 셸 |

**실행 순서:**
1. `python3 01-build-cve-2023-38831.py` → `build/` 에 ZIP 생성, SHA-256 기록
2. `bash 02-c2-listener.sh` → 리스너 대기
3. ZIP을 웹 EC2로 전송 (base64 인코딩 또는 C2 터널 경유)
4. 웹 EC2 셸에서 `swaks` 메일 발송 (`03-swaks-send-phishing.sh` 참고)
5. **사용자 역할 팀원이** SKY-PC01에서 메일 열기 → WinRAR → 미끼 더블클릭
6. 셸 연결 확인 (Kali 리스너)
7. 셸 정찰: `whoami /all`, `nltest /dclist:`, `net group "Domain Admins" /domain`

---

### 2.3 — 3단계: AD 내부 이동 · 도메인 장악

| 항목 | 내용 |
| --- | --- |
| **ATT&CK** | T1087.002, T1069.002, T1558.003, T1003.001, T1550.002 |
| **경로** | SKY-PC01(2단계 셸) → SKY-DC01 (LDAP/SMB/Kerberos) |

**Kali 도구:**

| 도구 | 용도 | 설치 |
| --- | --- | --- |
| BloodHound + neo4j | AD 그래프 분석 | `kali-setup.sh` |
| Impacket `GetUserSPNs` | Kerberoasting (대안) | `kali-setup.sh` |
| `hashcat` (13100) | TGS 오프라인 크랙 | `kali-setup.sh` |
| `/usr/share/wordlists/rockyou.txt` | 사전 | Kali 기본 (gunzip 필요) |

**SKY-PC01로 전송할 도구** (→ `tools/`):

| 도구 | 용도 | 실행 위치 |
| --- | --- | --- |
| `SharpHound.exe` | AD 수집 (All) | SKY-PC01 |
| `mimikatz.exe` | LSASS 덤프, PtH | SKY-PC01 |
| `Rubeus.exe` (선택) | Kerberoasting (SKY-PC01에서 직접) | SKY-PC01 |

**스크립트:**

| 파일 | 용도 | 실행 위치 |
| --- | --- | --- |
| `sharphound-collect.ps1` | SharpHound 실행 + 후속 Mimikatz/PtH 안내 | SKY-PC01 |
| `01-kerberoast-impacket.sh` | Impacket 또는 Rubeus 사용법 안내 | Kali / SKY-PC01 |
| `02-crack-tgs.sh` | hashcat TGS 크랙 | Kali |

**실행 순서:**
1. SharpHound → ZIP을 Kali로 전송 → BloodHound 임포트 (A3-01~02)
2. Kerberoasting: Rubeus(PC) 또는 Impacket(Kali) → TGS 해시 (A3-03)
3. `bash 02-crack-tgs.sh /tmp/tgs.txt` → `EMP-011`, `svc_backup` 크랙 (A3-04)
4. `EMP-011`(GG_ITOps→로컬 Admin, D-35)로 `runas` → Mimikatz LSASS 덤프 (A3-05)
5. PtH: `sekurlsa::pth` 또는 Impacket `wmiexec` → SKY-DC01 DA (A3-06)
6. 장악 확인: `whoami /groups`, DC 공유 접근 (A3-07)

> 크랙 결과는 레포에 커밋하지 않는다. 실습 종료 시 삭제.

---

### 2.4 — 4단계: 워터링홀 · 공급망 확산

| 항목 | 내용 |
| --- | --- |
| **ATT&CK** | T1189, T1080, T1565.001 |
| **경로 4-①** | 웹 EC2 셸 → `downloads/` 파일 교체 → 거래처 다운로드 |
| **경로 4-②** | DA(PC) → `\\SKY-FS01\Finance` 결산 파일 오염 (D-54) |

**Kali 도구:** 2단계 CVE 빌더 재사용 (페이로드는 표식만, 리버스셸 없음)

**스크립트:**

| 파일 | 용도 | 실행 위치 |
| --- | --- | --- |
| `01-build-watering-zip.sh` | 표식 전용 모사 ZIP 빌드 | Kali |
| `02-replace-portal-download.sh` | 파일 교체·결산 오염 명령 안내 | 웹 EC2 / DC |

**실행 순서:**
1. `bash 01-build-watering-zip.sh` → 표식 ZIP 생성
2. ZIP을 웹 EC2로 전송 → `downloads/` 덮어쓰기 (A4-02)
3. (선택) `touch -r` mtime 조작 (A4-03)
4. 거래처 역할 단말이 다운로드 2~3회 (A4-04)
5. DA 세션에서 `\\SKY-FS01\Finance` 결산 파일 교체 (A4-05, D-54)

---

### 2.5 — 5단계: 유출 · 랜섬웨어 모사 · 안티포렌식

| 항목 | 내용 |
| --- | --- |
| **ATT&CK** | T1005, T1560, T1048, T1041, T1486(모사), T1070.001, T1070.006 |
| **경로** | DC → DB 덤프 → curl HTTP → Kali 수신 / PC·DC 로그삭제·타임스톰핑 |

**Kali 도구:**

| 도구 | 용도 | 설치 |
| --- | --- | --- |
| `python3` | HTTP 유출 수신 서버 | 기본 |

**스크립트:**

| 파일 | 용도 | 실행 위치 |
| --- | --- | --- |
| `01-exfil-receiver.py` | HTTP POST 업로드 수신 서버 | Kali |
| `02-exfil-commands.sh` | DB 덤프 + curl 전송 명령 안내 | SKY-DC01 |
| `03-skylock-ransom-sim.ps1` | .SKYLOCK 확장자 변경 + 랜섬노트 | SKY-PC01 / DC공유 |
| `04-antiforensics-sim.ps1` | EVTX 내보내기 → `wevtutil cl` → 타임스톰핑 | SKY-PC01 / DC |
| `05-restore-extensions.ps1` | .SKYLOCK 확장자 원복 | SKY-PC01 |

**실행 순서:**
1. Kali: `python3 01-exfil-receiver.py --port 8080`
2. DC: `schtasks /query` → `backup_admin` 평문 확보 (A5-01)
3. DC: `mysql` → `shipment_recipients` 덤프 (A5-02) → 압축 (A5-03)
4. DC: `curl` POST → Kali 유출 (A5-04)
5. PC: `.\03-skylock-ransom-sim.ps1` → .SKYLOCK + 랜섬노트 (A5-05)
6. PC/DC: `.\04-antiforensics-sim.ps1` → EVTX 삭제 + 타임스톰핑 (A5-06~07)

> 유출 수신 파일·크랙 결과는 실습 종료 후 즉시 삭제.
> 랜섬웨어 모사는 확장자 변경만 — 실제 암호화 없음 (S-08).

---

## 3. 디렉터리 구조

```
attack/
├── README.md                           ← 이 문서
├── kali-setup.sh                       ← 도구 일괄 설치
├── .gitattributes                      ← LF 강제
├── common/
│   └── targets.env.example             ← 환경변수 템플릿
├── tools/                              ← SharpHound·Mimikatz (Git 미포함)
├── stage1-log4shell-db/
│   ├── RUNBOOK.md                      ← 실행 가이드 (정찰 → JNDI → DB)
│   ├── ReverseShell.java               ← JNDI 리버스셸 클래스
│   ├── 01-ssh-tunnel-and-servers.sh    ← [준비] 터널 + 서버 (tmux)
│   ├── 02-send-jndi-payload.sh         ← (참고용, RUNBOOK으로 대체)
│   └── 03-db-enum-webapp-user.sql      ← DB 열거 쿼리
├── stage2-phishing-winrar/
│   ├── RUNBOOK.md                      ← 실행 가이드 (반입 → 메일 → 셸)
│   ├── payload.bat                     ← 모사 페이로드 (표식 + 셸)
│   ├── 01-build-cve-2023-38831.py      ← [준비] CVE ZIP 빌더
│   ├── 02-c2-listener.sh              ← [준비] C2 리스너
│   └── 03-swaks-send-phishing.sh       ← (참고용, RUNBOOK으로 대체)
├── stage3-ad-lateral/
│   ├── RUNBOOK.md                      ← 실행 가이드 (AD정찰 → 크랙 → PtH)
│   ├── sharphound-collect.ps1          ← (참고용, RUNBOOK으로 대체)
│   ├── 01-kerberoast-impacket.sh       ← (참고용, RUNBOOK으로 대체)
│   └── 02-crack-tgs.sh               ← [준비] hashcat 크랙
├── stage4-wateringhole-supply/
│   ├── RUNBOOK.md                      ← 실행 가이드 (파일교체 → 오염)
│   ├── 01-build-watering-zip.sh        ← [준비] 표식 ZIP 빌드
│   └── 02-replace-portal-download.sh   ← (참고용, RUNBOOK으로 대체)
└── stage5-exfil-skylock/
    ├── RUNBOOK.md                      ← 실행 가이드 (유출 → 랜섬 → 안티포렌식)
    ├── 01-exfil-receiver.py            ← [준비] HTTP 유출 수신
    ├── 02-exfil-commands.sh            ← (참고용, RUNBOOK으로 대체)
    ├── 03-skylock-ransom-sim.ps1       ← [실행] .SKYLOCK 모사
    ├── 04-antiforensics-sim.ps1        ← [실행] 로그삭제 + 타임스톰핑
    ├── 05-restore-extensions.ps1       ← [원복] 확장자 복원
    └── dummy-data/결산/                ← 더미 결산 파일 34개
```

## 4. 안전 수칙 요약 (반드시 준수)

| 규칙 | 요점 |
| --- | --- |
| **S-01** | ALB SG에 `0.0.0.0/0` 금지 — Kali·팀 IP `/32`만 |
| **S-06** | 공개 레드팀 도구는 **랩 자산 대상만**. 야생 악성코드·실제 랜섬웨어 금지 |
| **S-07** | 모사 파일(.zip, .SKYLOCK) 랩 외부 반출·Git 커밋 금지 |
| **S-08** | 랜섬웨어 모사 = 확장자 변경만, 실제 암호화 금지, 더미 파일 한정 |
| **S-09** | 개인정보는 합성 데이터만 |
| **S-10** | AWS 키·SSH 개인키·개인 IP 레포에 남기지 않음 |
| **S-11** | 공격 대상은 프로젝트 자산 한정 |

## 5. 공격 전 체크리스트 (`safety-checklist.md` §2)

- [ ] 교육장 공인 IP → `allowed_cidrs` · `c2_ssh_allowed_cidrs` 갱신
- [ ] ALB SG `0.0.0.0/0` 없음 확인
- [ ] 웹·GW·C2 EC2 `running`, WireGuard 핸드셰이크 < 180초
- [ ] Wazuh 에이전트 전부 `Active`
- [ ] 전 자산 시각 오프셋 < 1초 (UTC)
- [ ] 룰 상태 OFF 확인
- [ ] VM 스냅샷 · DB 백업 확보
- [ ] `common/targets.env` 채우기 완료
