# ============================================================
# 5단계 — .SKYLOCK 확장자 원복
# ============================================================
# 03-skylock-ransom-sim.ps1 이 남긴 로그를 읽어 원래 파일명으로 복원.
# VM 스냅샷 복원 대신 가벼운 원복이 필요할 때 사용.
# ============================================================

param(
    [string]$LogPath = (Join-Path $env:TEMP "skylock_rename_log.csv")
)

Write-Host "=============================================="
Write-Host " .SKYLOCK 확장자 원복"
Write-Host " 로그: $LogPath"
Write-Host "=============================================="

if (-not (Test-Path $LogPath)) {
    Write-Host "[!] 원복 로그 없음: $LogPath"
    Write-Host "    03-skylock-ransom-sim.ps1 을 먼저 실행했어야 합니다."
    exit 1
}

$Entries = Import-Csv -Path $LogPath -Encoding utf8
$Restored = 0

foreach ($Entry in $Entries) {
    if (Test-Path $Entry.Renamed) {
        Rename-Item -Path $Entry.Renamed -NewName (Split-Path $Entry.Original -Leaf) -ErrorAction SilentlyContinue
        if ($?) {
            Write-Host "  [OK] $($Entry.Renamed) -> $(Split-Path $Entry.Original -Leaf)"
            $Restored++
        }
    } else {
        Write-Host "  [!] 없음: $($Entry.Renamed)"
    }
}

# 랜섬노트 삭제
Get-ChildItem -Path "C:\Users\Public\Documents\결산", "\\SKY-FS01\Finance" `
  -Filter "README_SKYLOCK.txt" -ErrorAction SilentlyContinue | ForEach-Object {
    Remove-Item $_.FullName -Force
    Write-Host "  [DEL] $($_.FullName)"
}

Write-Host ""
Write-Host "=============================================="
Write-Host " 원복 완료: $Restored / $($Entries.Count) 파일"
Write-Host "=============================================="
