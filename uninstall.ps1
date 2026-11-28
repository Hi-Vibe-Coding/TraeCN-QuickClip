# ============================================================
#  QuickClip — 彻底卸载
#  移除右键菜单 + 停止并移除后台收集器 + 删除残留数据
#  由 卸载.bat 调用；也可在 PowerShell 里直接运行
# ============================================================
$ErrorActionPreference = "Stop"

$scriptDir = $PSScriptRoot
$uninstallMenu      = Join-Path $scriptDir "uninstall-menu.ps1"
$uninstallCollector = Join-Path $scriptDir "uninstall-collector.ps1"

Write-Host ""
Write-Host "=============== QuickClip 彻底卸载 ===============" -ForegroundColor Green

# 1) 移除右键菜单
& $uninstallMenu

# 2) 停止收集器 + 移除开机自启
& $uninstallCollector

# 3) 删除残留数据（待存区 + 格式配置）
$baseDir = Join-Path $env:LOCALAPPDATA "QuickClip"
if (Test-Path -LiteralPath $baseDir) {
    Remove-Item -LiteralPath $baseDir -Recurse -Force
    Write-Host "已删除残留数据：$baseDir"
}
else {
    Write-Host "无残留数据：$baseDir"
}

Write-Host ""
Write-Host "彻底卸载完成。右键菜单如仍显示，注销重登一次即可。" -ForegroundColor Green
Write-Host ""
