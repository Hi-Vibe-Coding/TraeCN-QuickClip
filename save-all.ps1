# ============================================================
#  QuickClip — 批量落盘
#  作用：把后台收集器缓存的多张图片，一次性保存到目标文件夹，
#        命名 图片_<时间戳>-01.png / -02.png / ...
#  由右键菜单调用，参数 -OutDir 来自 %V/%1（当前文件夹）
# ============================================================
param(
    [string]$OutDir = "",
    [switch]$Silent
)

$ErrorActionPreference = "Stop"

Add-Type -AssemblyName PresentationCore

# ---- 保存格式开关：默认 JPG，可切 PNG（%LOCALAPPDATA%\QuickClip\format.txt 内容写 JPG 或 PNG） ----
$fmtFile = Join-Path $env:LOCALAPPDATA "QuickClip\format.txt"
$fmt = "JPG"
if (Test-Path -LiteralPath $fmtFile) {
    $v = ((Get-Content -LiteralPath $fmtFile -Raw).Trim().ToUpper())
    if ($v -eq "PNG") { $fmt = "PNG" }
    elseif ($v -eq "JPG" -or $v -eq "JPEG") { $fmt = "JPG" }
}
$ext = if ($fmt -eq "PNG") { ".png" } else { ".jpg" }

function Save-ClipImage([System.Windows.Media.Imaging.BitmapSource]$img, [string]$path) {
    if ($fmt -eq "PNG") {
        $encoder = New-Object System.Windows.Media.Imaging.PngBitmapEncoder
        $frame   = [System.Windows.Media.Imaging.BitmapFrame]::Create($img)
    } else {
        # JPG 不支持透明通道，先转成不透明 Bgr32（丢弃 alpha）
        $conv = New-Object System.Windows.Media.Imaging.FormatConvertedBitmap($img, [System.Windows.Media.PixelFormats]::Bgr32, $null, 0)
        $encoder = New-Object System.Windows.Media.Imaging.JpegBitmapEncoder
        $encoder.QualityLevel = 90
        $frame = [System.Windows.Media.Imaging.BitmapFrame]::Create($conv)
    }
    $encoder.Frames.Add($frame)
    $stream = [System.IO.File]::Create($path)
    try { $encoder.Save($stream) } finally { $stream.Close() }
}

function Load-Png([string]$path) {
    $fs = [System.IO.File]::OpenRead($path)
    try {
        $decoder = New-Object System.Windows.Media.Imaging.PngBitmapDecoder(
            $fs,
            [System.Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat,
            [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
        return $decoder.Frames[0]
    }
    finally {
        $fs.Close()
    }
}

$staging = Join-Path $env:LOCALAPPDATA "QuickClip\staging"

if ([string]::IsNullOrWhiteSpace($OutDir)) {
    $OutDir = Join-Path ([Environment]::GetFolderPath("MyPictures")) "QuickClip"
}
if (-not (Test-Path -LiteralPath $OutDir)) {
    New-Item -ItemType Directory -Path $OutDir -Force | Out-Null
}

$files = @(Get-ChildItem -LiteralPath $staging -Filter *.png -ErrorAction SilentlyContinue | Sort-Object Name)

if ($files.Count -eq 0) {
    # 待存区为空：先尝试直接读剪贴板（兜底，例如收集器未运行、或尚未收集到图片时）
    Add-Type -AssemblyName PresentationCore
    $img = $null
    for ($t = 0; $t -lt 5; $t++) {
        try {
            if ([System.Windows.Clipboard]::ContainsImage()) {
                $img = [System.Windows.Clipboard]::GetImage()
            }
            break
        }
        catch { Start-Sleep -Milliseconds 100 }
    }

    if ($null -ne $img) {
        # 剪贴板里有图，直接保存单张
        $stamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $name  = "图片_${stamp}-01$ext"
        $dest  = Join-Path $OutDir $name
        $j = 2
        while (Test-Path -LiteralPath $dest) {
            $name = "图片_${stamp}-01_${j}$ext"
            $dest = Join-Path $OutDir $name
            $j++
        }
        Save-ClipImage $img $dest
        try { [System.Windows.Clipboard]::Clear() } catch { }
        exit 0
    }

    # 剪贴板里也没有图片 -> 弹出可见提示（用 WScript.Popup，隐藏窗口下也能显示到最前）
    $ws = New-Object -ComObject WScript.Shell
    [void]$ws.Popup("当前剪切板没有图片", 0, "QuickClip", 48)
    exit 0
}

$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$count = 0
foreach ($f in $files) {
    $count++
    $name = ("图片_{0}-{1:d2}{2}" -f $stamp, $count, $ext)
    $dest = Join-Path $OutDir $name
    $j = 2
    while (Test-Path -LiteralPath $dest) {
        $name = ("图片_{0}-{1:d2}_{2}{3}" -f $stamp, $count, $j, $ext)
        $dest = Join-Path $OutDir $name
        $j++
    }
    if ($fmt -eq "PNG") {
        Move-Item -LiteralPath $f.FullName -Destination $dest
    } else {
        $src = Load-Png $f.FullName
        Save-ClipImage $src $dest
        Remove-Item -LiteralPath $f.FullName -Force
    }
}

# 批量保存后清空剪贴板，避免最后一张残留导致重复
Add-Type -AssemblyName PresentationCore
try { [System.Windows.Clipboard]::Clear() } catch { }

if (-not $Silent) {
    Add-Type -AssemblyName System.Windows.Forms
    [void][System.Windows.Forms.MessageBox]::Show(
        "已保存 $count 张图片到：`n$OutDir",
        "QuickClip",
        [System.Windows.Forms.MessageBoxButtons]::OK,
        [System.Windows.Forms.MessageBoxIcon]::Information,
        [System.Windows.Forms.MessageBoxDefaultButton]::Button1,
        [System.Windows.Forms.MessageBoxOptions]::DefaultDesktopOnly
    )
}