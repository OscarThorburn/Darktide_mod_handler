# Reads mod_load_order.txt from the mods folder and adds any missing entries
# to mods_config.json. New entries require a NexusId to be filled in manually.

function Invoke-Scan {
    $LoadOrderFile = Join-Path $Config.ModsFolder 'mod_load_order.txt'
    if (-not (Test-Path $LoadOrderFile)) {
        Write-Error "mod_load_order.txt not found at: $LoadOrderFile"
        exit 1
    }

    $ModNames = Get-Content $LoadOrderFile |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ -ne '' }

    $ExistingNames = @($Config.Mods | ForEach-Object { $_.Name })
    $Added = 0

    foreach ($Name in $ModNames) {
        if ($ExistingNames -contains $Name) {
            Write-Host "  [exists] $Name" -ForegroundColor DarkGray
        }
        else {
            $Config.Mods += [PSCustomObject]@{
                Name             = $Name
                NexusId          = $null
                InstalledFileId  = $null
                InstalledVersion = $null
            }
            Write-Host "  [added]  $Name  (set NexusId manually)" -ForegroundColor Yellow
            $Added++
        }
    }

    if ($Added -gt 0) {
        Save-Config
        Write-Host "`n$Added new mod(s) added to mods_config.json." -ForegroundColor Green
        Write-Host "Open mods_config.json and fill in the NexusId for each new entry."
        Write-Host "Find a mod's ID in its Nexus Mods URL: nexusmods.com/warhammer40kdarktide/mods/{ID}"
    }
    else {
        Write-Host 'No new mods to add — config already up to date.' -ForegroundColor Green
    }
}
