# Saves the in-memory $Config object back to mods_config.json.
# Relies on $Config and $ConfigPath being defined in the caller scope (dot-sourced).

function Save-Config {
    $Config | ConvertTo-Json -Depth 10 | Set-Content $ConfigPath -Encoding UTF8
    Write-Host '  mods_config.json saved.' -ForegroundColor DarkGray
}
