# ============================================================
# 5단계 — .SKYLOCK XOR 복호화 + 원복
# ============================================================
# 03-skylock-ransom-sim.ps1 이 남긴 로그를 읽어 XOR 복호화 후
# 원래 파일명으로 복원. 복호화 키: 0x5B (D-56, S-08)
# ============================================================

param(
    [string]$LogPath = (Join-Path $env:TEMP "skylock_rename_log.csv")
)

$XorKey = 0x5B

Write-Host "=============================================="
Write-Host " .SKYLOCK XOR 복호화 + 원복"
Write-Host " 복호화 키: 0x$($XorKey.ToString('X2'))"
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
    $EncPath = $Entry.Encrypted
    if (-not $EncPath) { $EncPath = $Entry.Renamed }
    if (Test-Path $EncPath) {
        $Bytes = [System.IO.File]::ReadAllBytes($EncPath)
        for ($i = 0; $i -lt $Bytes.Length; $i++) {
            $Bytes[$i] = $Bytes[$i] -bxor $XorKey
        }
        [System.IO.File]::WriteAllBytes($Entry.Original, $Bytes)
        Remove-Item -Path $EncPath -Force
        Write-Host "  [OK] $EncPath -> $(Split-Path $Entry.Original -Leaf)"
        $Restored++
    } else {
        Write-Host "  [!] 없음: $EncPath"
    }
}

Get-ChildItem -Path "C:\Users\Public\Documents\결산", "\\SKY-FS01\Finance" `
  -Filter "README_SKYLOCK.txt" -ErrorAction SilentlyContinue | ForEach-Object {
    Remove-Item $_.FullName -Force
    Write-Host "  [DEL] $($_.FullName)"
}

Write-Host ""
Write-Host "=============================================="
Write-Host " 원복 완료: $Restored / $($Entries.Count) 파일"
Write-Host "=============================================="
