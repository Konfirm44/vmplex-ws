<#
.SYNOPSIS
    Builds hvintegrate and publishes VMPlex as a single-file executable using the dotnet CLI.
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

$repoRoot = $PSScriptRoot
$hvProject = Join-Path $repoRoot "hvintegrate\hvintegrate.csproj"
$vmplexProject = Join-Path $repoRoot "VMPlex\VMPlex.csproj"

Write-Host "Building hvintegrate ($Configuration)..."
dotnet build $hvProject -c $Configuration -v minimal
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$profiles = if ($Profile -eq "All") { @("SelfContained", "FrameworkDependent") } else { @($Profile) }

foreach ($p in $profiles) {
    Write-Host ""
    Write-Host "Publishing VMPlex ($p, $Configuration)..."
    dotnet publish $vmplexProject -c $Configuration /p:PublishProfile=$p -v minimal
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    $outDir = Join-Path $repoRoot "bin\Publish\$p"
    $exe = Join-Path $outDir "VMPlex.exe"
    if (Test-Path $exe) {
        $sizeMb = [Math]::Round((Get-Item $exe).Length / 1MB, 2)
        Write-Host "Published: $exe ($sizeMb MB)"
    }
}
