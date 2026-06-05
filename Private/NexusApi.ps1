# Nexus Mods API helpers.
# Relies on $Config being defined in the caller scope (dot-sourced).

function Invoke-NexusApi {
    param([string]$Path)
    try {
        return Invoke-RestMethod `
            -Uri     "https://api.nexusmods.com$Path" `
            -Method  Get `
            -Headers @{ apikey = $Config.ApiKey; Accept = 'application/json' }
    }
    catch {
        $code = $_.Exception.Response?.StatusCode.value__
        throw "Nexus API $code for $Path : $($_.Exception.Message)"
    }
}

function Get-LatestMainFile {
    param([int]$NexusId)
    $Response = Invoke-NexusApi "/v1/games/$($Config.GameDomain)/mods/$NexusId/files.json"
    # Filter to MAIN category only, newest first
    return $Response.files |
        Where-Object { $_.category_name -ieq 'MAIN' } |
        Sort-Object uploaded_timestamp -Descending |
        Select-Object -First 1
}
