# Scans the Downloads folder for zip files modified in the last 24 hours,
# extracts them into the mods folder (replacing existing versions), and
# updates InstalledFileId/InstalledVersion in mods_config.json.

function Invoke-Install {
    $DownloadsFolder = $Config.DownloadsFolder
    $ModsFolder      = $Config.ModsFolder

    # Always back up before making any changes
    Invoke-Backup
    Write-Host ''

    foreach ($Folder in @($DownloadsFolder, $ModsFolder)) {
        if (-not (Test-Path $Folder)) {
            Write-Error "Folder not found: $Folder"
            exit 1
        }
    }

    $Cutoff = (Get-Date).AddHours(-24)
    $Zips = Get-ChildItem -Path $DownloadsFolder -Filter '*.zip' |
        Where-Object { $_.LastWriteTime -gt $Cutoff } |
        Sort-Object LastWriteTime

    if ($Zips.Count -eq 0) {
        Write-Host "No zip files found in Downloads folder modified in the last 24 h." -ForegroundColor Yellow
        Write-Host "Path checked: $DownloadsFolder"
        return
    }

    Write-Host "Found $($Zips.Count) zip(s) to process:"
    $Zips | ForEach-Object { Write-Host "  $($_.Name)" }
    Write-Host ''

    $TempBase = Join-Path $env:TEMP 'DarktideModInstall'

    foreach ($Zip in $Zips) {
        Write-Host "Processing: $($Zip.Name)" -ForegroundColor Cyan

        # Extract to a unique temp location
        $TempDir = Join-Path $TempBase ([System.IO.Path]::GetFileNameWithoutExtension($Zip.Name))
        if (Test-Path $TempDir) { Remove-Item $TempDir -Recurse -Force }
        New-Item -ItemType Directory -Path $TempDir -Force | Out-Null

        try {
            Expand-Archive -Path $Zip.FullName -DestinationPath $TempDir -Force
        }
        catch {
            Write-Warning "  Failed to extract $($Zip.Name): $_"
            continue
        }

        $TopItems   = Get-ChildItem -Path $TempDir
        $TopFolders = $TopItems | Where-Object { $_.PSIsContainer }
        $TopFiles   = $TopItems | Where-Object { -not $_.PSIsContainer }

        if ($TopFolders.Count -ge 1 -and $TopFiles.Count -eq 0) {
            # One or more mod folders inside the zip — install each one
            $ModSources = $TopFolders | ForEach-Object { @{ Path = $_.FullName; Name = $_.Name } }
        }
        else {
            # Files (possibly mixed with folders) at root — treat entire extract as one mod.
            # Infer mod name from zip filename; strip trailing version tags like -1-2-0 or _v1.2.0
            $InferredName = [System.IO.Path]::GetFileNameWithoutExtension($Zip.Name)
            $InferredName = $InferredName -replace '[-_]v?\d[\d\.\-]*$', ''
            $ModSources = @(@{ Path = $TempDir; Name = $InferredName })
        }

        foreach ($Source in $ModSources) {
            $Dest        = Join-Path $ModsFolder $Source.Name
            $ReplaceNote = if (Test-Path $Dest) { ' (replacing existing)' } else { '' }

            Write-Host "  -> '$($Source.Name)'$ReplaceNote"

            if (Test-Path $Dest) { Remove-Item $Dest -Recurse -Force }
            Copy-Item $Source.Path -Destination $Dest -Recurse

            Write-Host "     Installed to: $Dest" -ForegroundColor Green

            # Update InstalledFileId in config if we have an API key and a matching entry
            $ModEntry = $Config.Mods | Where-Object { $_.Name -eq $Source.Name } | Select-Object -First 1
            if ($ModEntry -and $ModEntry.NexusId -and
                $Config.ApiKey -and $Config.ApiKey -ne 'YOUR_API_KEY_HERE') {
                try {
                    $Latest = Get-LatestMainFile -NexusId $ModEntry.NexusId
                    if ($Latest) {
                        $ModEntry.InstalledFileId  = $Latest.file_id
                        $ModEntry.InstalledVersion = $Latest.version
                        Write-Host "     Config updated: v$($Latest.version) (file_id $($Latest.file_id))" -ForegroundColor DarkGray
                    }
                }
                catch {
                    Write-Warning "     Could not update config for '$($Source.Name)': $_"
                }
            }
        }
    }

    Save-Config

    # Clean up temp folder
    if (Test-Path $TempBase) { Remove-Item $TempBase -Recurse -Force }

    Write-Host "`nInstallation complete." -ForegroundColor Green
}
