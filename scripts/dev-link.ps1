# Links the Forever AddOns folder to this repo with a directory junction (no admin rights needed).
# Usage: powershell -ExecutionPolicy Bypass -File scripts\dev-link.ps1 [-AddOns <path>]
param(
  [string]$AddOns = 'C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns'
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
$link = Join-Path $AddOns 'Waystation'

if (-not (Test-Path $AddOns)) { throw "AddOns folder not found: $AddOns" }
if (-not (Test-Path (Join-Path $repo 'Libs\LibStub\LibStub.lua'))) {
  throw "Libs/ is missing. Run 'sh scripts/fetch-libs.sh' from the repo root first."
}

if (Test-Path $link) {
  $item = Get-Item $link -Force
  if ($item.LinkType -eq 'Junction' -and $item.Target -contains $repo) {
    Write-Output "Already linked: $link -> $repo"
    return
  }
  throw "$link exists and is not a junction to this repo. Remove it first."
}

New-Item -ItemType Junction -Path $link -Target $repo | Out-Null
Write-Output "Linked: $link -> $repo"
