#Requires -Version 5.1
<#
.SYNOPSIS
    Checks for Darktide mod updates on Nexus Mods and installs downloaded zip files.

.DESCRIPTION
    -Check  : Queries the Nexus Mods API for each mod in mods_config.json.
              Any mod with a newer file available will have its Nexus "Files" tab
              opened in the browser for manual download (required for non-Premium accounts).

    -Install: Creates a backup, then scans the DownloadsFolder for zip files modified
              in the last 24 hours, extracts them into the mods folder (replacing existing
              versions), and updates InstalledFileId/InstalledVersion in mods_config.json.

    -Backup : Creates a timestamped backup of both the mods folder and the Darktide
              settings folder. Old backups beyond MaxBackups are pruned automatically.

    -Scan   : Reads mod_load_order.txt from the mods folder and adds any missing
              entries to mods_config.json. You will need to fill in NexusId manually
              for each new entry before -Check will work for that mod.

.EXAMPLE
    .\Update-DarktideMods.ps1 -Scan             # First-time setup
    .\Update-DarktideMods.ps1 -Check            # See what needs updating
    .\Update-DarktideMods.ps1 -Install          # Apply downloaded zips
    .\Update-DarktideMods.ps1 -Check -Install   # Check, open browsers, then install

.NOTES
    Get your free Nexus Mods API key at: https://www.nexusmods.com/users/myaccount?tab=api
    Set it in mods_config.json under "ApiKey".
#>

[CmdletBinding()]
param(
    [switch]$Check,
    [switch]$Install,
    [switch]$Backup,
    [switch]$Scan
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

# ── Load config ───────────────────────────────────────────────────────────────

$ConfigPath = Join-Path $PSScriptRoot 'mods_config.json'

if (-not (Test-Path $ConfigPath)) {
    Write-Error "mods_config.json not found. Expected at: $ConfigPath"
    exit 1
}

$Config = Get-Content $ConfigPath -Raw | ConvertFrom-Json

# ── Dot-source private modules ────────────────────────────────────────────────

. "$PSScriptRoot\Private\Config.ps1"
. "$PSScriptRoot\Private\NexusApi.ps1"
. "$PSScriptRoot\Private\Invoke-Backup.ps1"
. "$PSScriptRoot\Private\Invoke-Scan.ps1"
. "$PSScriptRoot\Private\Invoke-Check.ps1"
. "$PSScriptRoot\Private\Invoke-Install.ps1"

# ── Dispatch ──────────────────────────────────────────────────────────────────

if (-not $Check -and -not $Install -and -not $Backup -and -not $Scan) {
    Write-Host @'
Usage:
  .\Update-DarktideMods.ps1 -Scan             First-time setup: populate config from mod_load_order.txt
  .\Update-DarktideMods.ps1 -Check            Check Nexus Mods for updates
  .\Update-DarktideMods.ps1 -Install          Backup then install downloaded zip files
  .\Update-DarktideMods.ps1 -Backup           Create a manual backup (mods + settings)
  .\Update-DarktideMods.ps1 -Check -Install   Check then install
'@ -ForegroundColor Cyan
    exit 0
}

if ($Scan)    { Invoke-Scan }
if ($Check)   { Invoke-Check }
if ($Backup)  { Invoke-Backup }
if ($Install) { Invoke-Install }
