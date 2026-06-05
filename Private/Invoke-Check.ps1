# Queries the Nexus Mods API for each mod in mods_config.json and opens the
# Nexus "Files" tab in the browser for any mod with a newer version available.

function Invoke-Check {
    if (-not $Config.ApiKey -or $Config.ApiKey -eq 'YOUR_API_KEY_HERE') {
        Write-Error 'Set your Nexus Mods API key in mods_config.json (ApiKey field).
Get it free at: https://www.nexusmods.com/users/myaccount?tab=api'
        exit 1
    }

    $NeedUpdate = [System.Collections.Generic.List[object]]::new()

    foreach ($Mod in $Config.Mods) {
        if (-not $Mod.NexusId) {
            Write-Warning "[$($Mod.Name)] Skipped — no NexusId configured."
            continue
        }

        Write-Host "  Checking $($Mod.Name) ..." -NoNewline

        try {
            $Latest = Get-LatestMainFile -NexusId $Mod.NexusId

            if ($null -eq $Latest) {
                Write-Host ' no MAIN file found on Nexus' -ForegroundColor Yellow
                continue
            }

            if ("$($Mod.InstalledFileId)" -eq "$($Latest.file_id)") {
                Write-Host " up to date ($($Latest.version))" -ForegroundColor Green
            }
            else {
                $Arrow = if ($Mod.InstalledVersion) { "$($Mod.InstalledVersion) -> $($Latest.version)" } else { $Latest.version }
                Write-Host " UPDATE AVAILABLE  $Arrow" -ForegroundColor Cyan
                $NeedUpdate.Add(@{ Mod = $Mod; Latest = $Latest })
            }
        }
        catch {
            Write-Host " ERROR: $_" -ForegroundColor Red
        }
    }

    Write-Host ''

    if ($NeedUpdate.Count -eq 0) {
        Write-Host 'All mods are up to date.' -ForegroundColor Green
    }
    else {
        Write-Host "$($NeedUpdate.Count) mod(s) need updating — opening Nexus Mods download pages..." -ForegroundColor Yellow
        foreach ($Entry in $NeedUpdate) {
            $Url = "https://www.nexusmods.com/$($Config.GameDomain)/mods/$($Entry.Mod.NexusId)?tab=files"
            Write-Host "  $($Entry.Mod.Name)  ->  $Url"
            Start-Process $Url
            Start-Sleep -Milliseconds 600   # slight delay so tabs open cleanly
        }
        Write-Host "`nDownload the files, then run with -Install to apply them." -ForegroundColor Yellow
    }
}
