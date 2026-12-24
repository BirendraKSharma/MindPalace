# Builds the three shipping zips - the ONLY things dist/ ever contains:
#   dist/MindPalace-windows.zip  README.md + install.ps1  (NSIS setup exe embedded)
#   dist/MindPalace-linux.zip    README.md + install.sh   (source tarball embedded) + uninstall.sh
#   dist/MindPalace-source.zip   source tree for developers (no palace data)
#
# The installers are assembled from the templates in installer-templates/.
#
# Usage:  powershell -File scripts\package.ps1 [-SkipBuild] [-NoData]
#   -SkipBuild  reuse the existing NSIS exe instead of running tauri build
#   -NoData     leave your palace (agent/data, mind.txt) out of the Linux bundle
param(
    [switch]$SkipBuild,
    [switch]$NoData
)
$ErrorActionPreference = 'Stop'
$repo = Split-Path -Parent $PSScriptRoot
$templates = Join-Path $repo 'installer-templates'
$dist = Join-Path $repo 'dist'
Set-Location $repo

# ── 1. Windows build ─────────────────────────────────────────────────
if (-not $SkipBuild) {
    Push-Location (Join-Path $repo 'app')
    if (-not (Test-Path 'node_modules')) {
        Write-Host "Installing npm packages (npm install)..." -ForegroundColor Cyan
        npm install
        if ($LASTEXITCODE -ne 0) { Pop-Location; throw "npm install failed" }
    }
    Write-Host "Building the app (npm run tauri build)..." -ForegroundColor Cyan
    npm run tauri build
    if ($LASTEXITCODE -ne 0) { Pop-Location; throw "tauri build failed" }
    Pop-Location
}
$setup = Get-ChildItem (Join-Path $repo 'app\src-tauri\target\release\bundle\nsis\*-setup.exe') -ErrorAction SilentlyContinue |
    Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $setup) { throw "No NSIS setup exe found - run without -SkipBuild first" }
Write-Host "Setup exe: $($setup.Name) ($([math]::Round($setup.Length/1MB,2)) MB)"

# ── 2. File sets ─────────────────────────────────────────────────────
# Source = code only. The Linux bundle adds your palace so it travels to
# the other machine; the source zip NEVER contains personal data.
$srcItems = @('app', 'installer-templates', 'scripts', '.claude/skills', 'README.md')
$linuxItems = $srcItems
if (-not $NoData) { $linuxItems += @('agent/data', 'mind.txt') }
$linuxItems = $linuxItems | Where-Object { Test-Path (Join-Path $repo $_) }
$excludes = @(
    '--exclude', 'app/node_modules*',
    '--exclude', 'app/src-tauri/target*',
    '--exclude', 'app/src-tauri/gen*',
    '--exclude', 'app/dist*'
)

# Everything is staged in TEMP so dist/ only ever holds the finished zips.
$work = Join-Path $env:TEMP 'mindpalace-package'
if (Test-Path $work) { Remove-Item $work -Recurse -Force }
New-Item -ItemType Directory -Force $work | Out-Null
New-Item -ItemType Directory -Force $dist | Out-Null

function New-ShippingZip([string]$stage, [string]$name) {
    $zip = Join-Path $dist "$name.zip"
    if (Test-Path $zip) { Remove-Item $zip -Force }
    Compress-Archive -Path $stage -DestinationPath $zip
}

# ── 3. MindPalace-linux.zip ──────────────────────────────────────────
# install.sh = template (LF endings) + base64 source tarball after __ARCHIVE__
Write-Host "Creating source tarball..." -ForegroundColor Cyan
$tgz = Join-Path $work 'mindpalace-src.tgz'
& tar -czf $tgz -C $repo @excludes @linuxItems
if ($LASTEXITCODE -ne 0) { throw "tar failed" }
Write-Host "Tarball: $([math]::Round((Get-Item $tgz).Length/1MB,2)) MB"

$stageL = Join-Path $work 'MindPalace-linux'
New-Item -ItemType Directory -Force $stageL | Out-Null
$sh = [IO.File]::ReadAllText((Join-Path $templates 'install.sh'))
$sh = $sh -replace "`r`n", "`n"
if (-not $sh.EndsWith("__ARCHIVE__`n")) { throw "install.sh template must end with the __ARCHIVE__ marker line" }
$b64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($tgz))
[IO.File]::WriteAllText((Join-Path $stageL 'install.sh'), $sh + $b64 + "`n")
# uninstall.sh ships beside it as-is (LF endings); install.sh --uninstall runs it
$un = [IO.File]::ReadAllText((Join-Path $templates 'uninstall.sh')) -replace "`r`n", "`n"
[IO.File]::WriteAllText((Join-Path $stageL 'uninstall.sh'), $un)
Copy-Item (Join-Path $templates 'README-linux.md') (Join-Path $stageL 'README.md')
New-ShippingZip $stageL 'MindPalace-linux'

# ── 4. MindPalace-windows.zip ────────────────────────────────────────
# install.ps1 = template + setup exe in a trailing block comment
$stageW = Join-Path $work 'MindPalace-windows'
New-Item -ItemType Directory -Force $stageW | Out-Null
$ps = [IO.File]::ReadAllText((Join-Path $templates 'install.ps1'))
$exeB64 = [Convert]::ToBase64String([IO.File]::ReadAllBytes($setup.FullName))
$payload = "`r`n<# __PAYLOAD__`r`n" + $exeB64 + "`r`n#>`r`n"
[IO.File]::WriteAllText((Join-Path $stageW 'install.ps1'), $ps + $payload)
Copy-Item (Join-Path $templates 'README-windows.md') (Join-Path $stageW 'README.md')
New-ShippingZip $stageW 'MindPalace-windows'

# ── 5. MindPalace-source.zip ─────────────────────────────────────────
$stageS = Join-Path $work 'MindPalace-source'
New-Item -ItemType Directory -Force $stageS | Out-Null
$srcTgz = Join-Path $work 'mindpalace-dev.tgz'
& tar -czf $srcTgz -C $repo @excludes @srcItems
if ($LASTEXITCODE -ne 0) { throw "tar (source) failed" }
& tar -xzf $srcTgz -C $stageS
if ($LASTEXITCODE -ne 0) { throw "tar extract (source) failed" }
New-ShippingZip $stageS 'MindPalace-source'

Remove-Item $work -Recurse -Force

Write-Host ""
Write-Host "dist/ ready:" -ForegroundColor Green
Get-ChildItem $dist -File | ForEach-Object {
    Write-Host ("  {0,-28} {1,8:N2} MB" -f $_.Name, ($_.Length / 1MB))
}
