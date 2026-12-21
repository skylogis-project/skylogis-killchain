# 5단계 — 랜섬웨어 모사

> 3단계 DA 세션(SKY-DC01/svc_backup PtH) 필요. 결산·Finance 파일 암호화 → (실습 종료 후) 원복.

---

## STEP 1 — 랜섬웨어 모사 (SKY-PC01 + SKY-FS01)

> SKY-PC01에서 실행. 두 경로 대상으로 확장자 변경.

```powershell
# A5-05: .SKYLOCK 확장자 변경 (암호화 없음, S-08)
.\03-skylock-ransom-sim.ps1
# 기본 대상:
#   C:\Users\Public\Documents\결산
#   \\SKY-FS01\Finance
```

**확인할 것:**
- 파일들이 `.xlsx.SKYLOCK`, `.docx.SKYLOCK`으로 변경
- `README_SKYLOCK.txt` 랜섬노트 생성
- 원복 로그: `%TEMP%\skylock_rename_log.csv`

---

## STEP 2 — 원복 (실습 종료 후)

```powershell
# 확장자 원복
.\05-restore-extensions.ps1

# 또는 VM 스냅샷으로 복원
```

---

## 완료 체크리스트

- [ ] `.SKYLOCK` 확장자 변경 (SKY-PC01 + SKY-FS01)
- [ ] 랜섬노트 생성 확인
- [ ] 시각 기록 (각 행위 ID별 UTC 타임스탬프)
- [ ] 크랙 결과는 실습 종료 후 삭제
