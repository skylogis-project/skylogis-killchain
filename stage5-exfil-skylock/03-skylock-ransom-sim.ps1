# ============================================================
# 5단계 — .SKYLOCK 랜섬웨어 모사 (A5-05)
# ============================================================
# SKY-PC01 + \\SKY-FS01\Finance 에서 실행 (D-53)
#
# 동작: 더미 파일 확장자를 .SKYLOCK 으로 변경 + 랜섬노트 생성
# 실제 암호화 없음 (S-08). 대상은 더미 파일만 (하드코딩).
#
# 원복: 05-restore-extensions.ps1
# ============================================================

param(
    [string]$TargetDir = "C:\Users\Public\Documents\결산",
    [string]$ShareDir  = "\\SKY-FS01\Finance"
)

Write-Host "=============================================="
Write-Host " 5단계: .SKYLOCK 랜섬웨어 모사"
Write-Host " 대상: $TargetDir, $ShareDir"
Write-Host " 모드: 확장자 변경만 (암호화 없음, S-08)"
Write-Host "=============================================="

# 대상 확장자
$Extensions = @("*.xlsx", "*.docx", "*.pdf", "*.csv", "*.txt")
$Renamed = @()

foreach ($Dir in @($TargetDir, $ShareDir)) {
    if (-not (Test-Path $Dir)) {
        Write-Host "[!] 경로 없음, 스킵: $Dir"
        continue
    }

    Write-Host ""
    Write-Host "[$Dir]"
    foreach ($Ext in $Extensions) {
        Get-ChildItem -Path $Dir -Filter $Ext -File -ErrorAction SilentlyContinue | ForEach-Object {
            $NewName = $_.FullName + ".SKYLOCK"
            Rename-Item -Path $_.FullName -NewName $NewName -ErrorAction SilentlyContinue
            if ($?) {
                $Renamed += [PSCustomObject]@{
                    Original = $_.FullName
                    Renamed  = $NewName
                    Time     = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
                }
                Write-Host "  [SKYLOCK] $($_.Name) -> $($_.Name).SKYLOCK"
            }
        }
    }
}

# 랜섬노트 생성
$NoteContent = @"
=== SKYLOCK RANSOMWARE ===

Your files have been encrypted by SKYLOCK.
All important documents have been locked with military-grade encryption.

To recover your files, contact us at:
  skylock_support@onion.example

Payment: 5 BTC to bc1q_SIMULATED_ADDRESS_LAB_ONLY

This is a SIMULATION for the SkyLogis security exercise.
No actual encryption was performed (S-08).

=== SKYLOCK RANSOMWARE ===
"@

foreach ($Dir in @($TargetDir, $ShareDir)) {
    if (Test-Path $Dir) {
        $NotePath = Join-Path $Dir "README_SKYLOCK.txt"
        $NoteContent | Out-File -FilePath $NotePath -Encoding utf8
        Write-Host ""
        Write-Host "  [NOTE] $NotePath"
    }
}

# 변경 목록 저장 (원복용)
$LogPath = Join-Path $env:TEMP "skylock_rename_log.csv"
$Renamed | Export-Csv -Path $LogPath -NoTypeInformation -Encoding utf8
Write-Host ""
Write-Host "=============================================="
Write-Host " 완료: $($Renamed.Count)개 파일 확장자 변경"
Write-Host " 원복 로그: $LogPath"
Write-Host " 원복 명령: .\05-restore-extensions.ps1"
Write-Host "=============================================="
