<#
.SYNOPSIS
    Builds hvintegrate and publishes VMPlex as a single-file executable.
.PARAMETER Profile
    Which publish profile(s) to build: All, SelfContained, or FrameworkDependent.
.PARAMETER Configuration
    Build configuration (default: Release).
#>
[CmdletBinding()]
param(
    [ValidateSet("All", "SelfContained", "FrameworkDependent")]
    [string]$Profile = "All",

    [ValidateSet("Release", "Debug")]
    [string]$Configuration = "Release"
)

$ErrorActionPreference = "Stop"

function Resolve-MSBuild {
    $cmd = Get-Command msbuild -ErrorAction SilentlyContinue
    if ($cmd) {
        return $cmd.Source
    }

    $vswhere = Join-Path ${env:ProgramFiles(x86)} "Microsoft Visual Studio\Installer\vswhere.exe"
    if (Test-Path $vswhere) {
        $found = & $vswhere -latest -products * -requires Microsoft.Component.MSBuild -find "MSBuild\**\Bin\MSBuild.exe" | Select-Object -First 1
        if ($found -and (Test-Path $found)) {
            return $found
        }
    }

    throw "MSBuild.exe not found. Install Visual Studio or Visual Studio Build Tools with MSBuild."
}

$msbuild = Resolve-MSBuild
$repoRoot = $PSScriptRoot
$hvProject = Join-Path $repoRoot "hvintegrate\hvintegrate.csproj"
$vmplexProject = Join-Path $repoRoot "VMPlex\VMPlex.csproj"

Write-Host "Using MSBuild: $msbuild"
Write-Host "Building hvintegrate ($Configuration)..."
& $msbuild $hvProject /t:Restore,Build /p:Configuration=$Configuration /v:minimal
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$profiles = if ($Profile -eq "All") { @("SelfContained", "FrameworkDependent") } else { @($Profile) }

foreach ($p in $profiles) {
    Write-Host ""
    Write-Host "Publishing VMPlex ($p, $Configuration)..."
    & $msbuild $vmplexProject /t:Restore,Publish /p:Configuration=$Configuration /p:PublishProfile=$p /v:minimal
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $outDir = Join-Path $repoRoot "bin\Publish\$p"
    $exe = Join-Path $outDir "VMPlex.exe"
    if (Test-Path $exe) {
        $sizeMb = [Math]::Round((Get-Item $exe).Length / 1MB, 2)
        Write-Host "Published: $exe ($sizeMb MB)"
    }
}
