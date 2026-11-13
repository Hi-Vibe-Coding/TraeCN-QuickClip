# ============================================================
#  QuickClip — 切换保存格式（JPG / PNG）
#  由 切换格式.bat 调用；也可在 PowerShell 里直接运行
# ============================================================
$base = Join-Path $env:LOCALAPPDATA "QuickClip"
New-Item -ItemType Directory -Path $base -Force | Out-Null
$f = Join-Path $base "format.txt"

$cur = "JPG"
if (Test-Path -LiteralPath $f) {
    $cur = (Get-Content -LiteralPath $f -Raw).Trim().ToUpper()
}

if ($cur -eq "PNG") {
    $new = "JPG"
} else {
    $new = "PNG"
}

[System.IO.File]::WriteAllText($f, $new)

Write-Host ""
Write-Host "  已切换保存格式为: $new" -ForegroundColor Green
Write-Host "  下次保存图片立即生效（无需重启收集器）" -ForegroundColor Gray
Write-Host ""
