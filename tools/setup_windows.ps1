$ErrorActionPreference = "Stop"
$ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$PluginDir = Join-Path $ProjectRoot "addons\cesium_godot"
$WorkDir = Join-Path $env:TEMP "3d-tiles-for-godot-ubdelivery"

Write-Host "UBDELIVERY - Godot 3D Tiles setup" -ForegroundColor Cyan
foreach ($tool in @("git", "python", "cmake")) {
    if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) {
        throw "$tool is required. Install it and rerun this script."
    }
}
if (-not (Get-Command scons -ErrorAction SilentlyContinue)) {
    Write-Host "Installing SCons for the current Python..." -ForegroundColor Yellow
    python -m pip install --user scons
}
if (-not (Get-Command scons -ErrorAction SilentlyContinue)) {
    $Scripts = Join-Path $env:APPDATA "Python\Python312\Scripts"
    if (Test-Path $Scripts) { $env:PATH = "$Scripts;$env:PATH" }
}
if (-not (Get-Command scons -ErrorAction SilentlyContinue)) {
    throw "SCons is not on PATH. Install with: py -m pip install scons"
}

if (Test-Path $WorkDir) { Remove-Item $WorkDir -Recurse -Force }
git clone --depth 1 --recurse-submodules https://github.com/Battle-Road-Labs/3D-Tiles-For-Godot.git $WorkDir
if ($LASTEXITCODE -ne 0) { throw "Could not clone 3D Tiles for Godot." }

$AddonSource = Join-Path $WorkDir "godot3dtiles\addons\cesium_godot"
if (-not (Test-Path $AddonSource)) { throw "Expected addon folder missing in upstream checkout." }
New-Item -ItemType Directory -Force -Path (Join-Path $ProjectRoot "addons") | Out-Null
Copy-Item $AddonSource (Join-Path $ProjectRoot "addons") -Recurse -Force

$Dll = Join-Path $WorkDir "godot3dtiles\bin\Godot3DTiles.windows.template_release.x86_64.dll"
if (-not (Test-Path $Dll)) {
    Write-Host "Building native GDExtension. Visual Studio 2022 C++ workload is required." -ForegroundColor Yellow
    Push-Location $WorkDir
    try {
        scons arch=x64 compileTarget=extension target=template_release production=yes
        if ($LASTEXITCODE -ne 0) { throw "SCons build failed." }
    } finally { Pop-Location }
}
$BinSource = Join-Path $WorkDir "godot3dtiles\bin"
$BinTarget = Join-Path $ProjectRoot "addons\cesium_godot\bin"
if (Test-Path $BinSource) {
    New-Item -ItemType Directory -Force -Path $BinTarget | Out-Null
    Copy-Item (Join-Path $BinSource "*") $BinTarget -Recurse -Force -ErrorAction SilentlyContinue
}
if (-not (Test-Path (Join-Path $ProjectRoot "addons\cesium_godot\Godot3DTiles.gdextension"))) {
    throw "GDExtension descriptor missing after install."
}

Write-Host "Plugin files installed. Open project.godot, enable cesium_godot in Project > Project Settings > Plugins." -ForegroundColor Green
Write-Host "Then follow MAP_SETUP.md to add Google 3D Tiles and configure attribution."
