# Builds the Windows desktop version of Mahjongg from the web build in the repo root.
#
#   powershell -ExecutionPolicy Bypass -File windows\build.ps1
#
# Output:
#   dist\Mahjongg\Mahjongg.exe        (run this; needs the files next to it)
#   dist\Mahjongg-win-x64.zip         (the same folder, zipped for sharing)
#
# Needs only what ships with Windows 10/11: the .NET Framework 4.x C# compiler
# and the Edge WebView2 Runtime. The WebView2 SDK is downloaded from nuget.org
# on the first build and cached in windows\.cache.

$ErrorActionPreference = 'Stop'

$WebView2Version = '1.0.4258.31'

$Root = Split-Path -Parent $PSScriptRoot
$Cache = Join-Path $PSScriptRoot '.cache'
$Dist = Join-Path $Root 'dist'
$Out = Join-Path $Dist 'Mahjongg'
$Zip = Join-Path $Dist 'Mahjongg-win-x64.zip'

$Csc = Join-Path $env:WINDIR 'Microsoft.NET\Framework64\v4.0.30319\csc.exe'
if (-not (Test-Path $Csc)) { throw "C# compiler not found at $Csc (.NET Framework 4.x is required)." }

# --- WebView2 SDK -----------------------------------------------------------
$Sdk = Join-Path $Cache "webview2-$WebView2Version"
if (-not (Test-Path $Sdk)) {
    New-Item -ItemType Directory -Force $Cache | Out-Null
    $Pkg = Join-Path $Cache "webview2-$WebView2Version.zip"
    Write-Host "Downloading WebView2 SDK $WebView2Version..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -UseBasicParsing -OutFile $Pkg `
        "https://api.nuget.org/v3-flatcontainer/microsoft.web.webview2/$WebView2Version/microsoft.web.webview2.$WebView2Version.nupkg"
    Expand-Archive -Path $Pkg -DestinationPath $Sdk
    Remove-Item $Pkg
}
$SdkLib = Join-Path $Sdk 'lib\net462'
$SdkLoader = Join-Path $Sdk 'runtimes\win-x64\native\WebView2Loader.dll'

# --- Clean output -----------------------------------------------------------
if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }
if (Test-Path $Zip) { Remove-Item -Force $Zip }
New-Item -ItemType Directory -Force $Out | Out-Null

# --- App icon (multi-size .ico built from the web app's 512px icon) ---------
Add-Type -AssemblyName System.Drawing
$IconPath = Join-Path $Cache 'Mahjongg.ico'
New-Item -ItemType Directory -Force $Cache | Out-Null
$Source = [Drawing.Image]::FromFile((Join-Path $Root 'icons\Icon-512.png'))
try {
    $Images = foreach ($Size in 16, 24, 32, 48, 64, 128, 256) {
        $Bmp = New-Object Drawing.Bitmap $Size, $Size
        $G = [Drawing.Graphics]::FromImage($Bmp)
        $G.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $G.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
        $G.DrawImage($Source, 0, 0, $Size, $Size)
        $G.Dispose()
        $Ms = New-Object IO.MemoryStream
        $Bmp.Save($Ms, [Drawing.Imaging.ImageFormat]::Png)
        $Bmp.Dispose()
        , @($Size, $Ms.ToArray())
    }
} finally { $Source.Dispose() }

$Fs = [IO.File]::Create($IconPath)
$W = New-Object IO.BinaryWriter $Fs
$W.Write([UInt16]0); $W.Write([UInt16]1); $W.Write([UInt16]$Images.Count)
$Offset = 6 + 16 * $Images.Count
foreach ($Img in $Images) {
    $Dim = if ($Img[0] -ge 256) { 0 } else { $Img[0] }
    $W.Write([Byte]$Dim); $W.Write([Byte]$Dim); $W.Write([Byte]0); $W.Write([Byte]0)
    $W.Write([UInt16]1); $W.Write([UInt16]32)
    $W.Write([UInt32]$Img[1].Length); $W.Write([UInt32]$Offset)
    $Offset += $Img[1].Length
}
foreach ($Img in $Images) { $W.Write([Byte[]]$Img[1]) }
$W.Close()

# --- Compile ----------------------------------------------------------------
Write-Host 'Compiling Mahjongg.exe...'
& $Csc /nologo /target:winexe /platform:x64 /optimize+ `
    "/out:$(Join-Path $Out 'Mahjongg.exe')" `
    "/win32icon:$IconPath" `
    /r:System.Windows.Forms.dll /r:System.Drawing.dll `
    "/r:$(Join-Path $SdkLib 'Microsoft.Web.WebView2.Core.dll')" `
    "/r:$(Join-Path $SdkLib 'Microsoft.Web.WebView2.WinForms.dll')" `
    (Join-Path $PSScriptRoot 'MahjonggApp.cs')
if ($LASTEXITCODE -ne 0) { throw "Compilation failed (csc exit code $LASTEXITCODE)." }

Copy-Item (Join-Path $SdkLib 'Microsoft.Web.WebView2.Core.dll') $Out
Copy-Item (Join-Path $SdkLib 'Microsoft.Web.WebView2.WinForms.dll') $Out
Copy-Item $SdkLoader $Out

# --- Web build (copied as-is) -----------------------------------------------
$Web = Join-Path $Out 'web'
New-Item -ItemType Directory -Force $Web | Out-Null
$Skip = '.git', '.claude', '.gitignore', 'windows', 'dist'
Get-ChildItem -Force $Root | Where-Object { $Skip -notcontains $_.Name } |
    ForEach-Object { Copy-Item -Recurse $_.FullName $Web }

# --- Zip ----------------------------------------------------------------------
Compress-Archive -Path $Out -DestinationPath $Zip

Write-Host ''
Write-Host "Built $(Join-Path $Out 'Mahjongg.exe')"
Write-Host "Zipped $Zip"
