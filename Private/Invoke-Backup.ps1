# Creates a timestamped backup of the mods folder and the Darktide settings folder.
# Both are zipped separately into BackupFolder.
# Automatically removes old backups beyond MaxBackups (per type) to save space.

function Invoke-Backup {
    $BackupFolder   = $Config.BackupFolder
    $ModsFolder     = $Config.ModsFolder
    $SettingsFolder = $Config.SettingsFolder
    $MaxBackups     = if ($Config.PSObject.Properties['MaxBackups']) { [int]$Config.MaxBackups } else { 5 }

    # ── Validate paths ────────────────────────────────────────────────────────

    foreach ($Entry in @(
        @{ Label = 'ModsFolder';     Path = $ModsFolder     }
        @{ Label = 'SettingsFolder'; Path = $SettingsFolder }
    )) {
        if (-not (Test-Path $Entry.Path)) {
            Write-Error "Backup failed — $($Entry.Label) not found: $($Entry.Path)"
            exit 1
        }
    }

    if (-not (Test-Path $BackupFolder)) {
        New-Item -ItemType Directory -Path $BackupFolder -Force | Out-Null
    }

    # ── Create zips ───────────────────────────────────────────────────────────

    $Timestamp    = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $ModsZip      = Join-Path $BackupFolder "${Timestamp}_mods.zip"
    $SettingsZip  = Join-Path $BackupFolder "${Timestamp}_settings.zip"

    Write-Host 'Creating backup...' -ForegroundColor Cyan

    Write-Host "  Mods:     $ModsZip"
    Compress-Archive -Path $ModsFolder -DestinationPath $ModsZip -Force

    Write-Host "  Settings: $SettingsZip"
    Compress-Archive -Path $SettingsFolder -DestinationPath $SettingsZip -Force

    Write-Host "  Backup complete." -ForegroundColor Green

    # ── Prune old backups ─────────────────────────────────────────────────────

    foreach ($Pattern in @('*_mods.zip', '*_settings.zip')) {
        $Old = Get-ChildItem -Path $BackupFolder -Filter $Pattern |
            Sort-Object Name -Descending |
            Select-Object -Skip $MaxBackups

        foreach ($File in $Old) {
            Write-Host "  Removing old backup: $($File.Name)" -ForegroundColor DarkGray
            Remove-Item $File.FullName -Force
        }
    }
}
