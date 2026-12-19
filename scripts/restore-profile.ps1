param([switch]$Install)
$ErrorActionPreference = "Stop"
$root = Split-Path $PSScriptRoot
$profile = Get-Content "$root\audit\current-profile.json" -Raw | ConvertFrom-Json
$homeCodex = Join-Path $HOME ".codex"
$report = Join-Path $env:LOCALAPPDATA ("Codex-restore-" + (Get-Date -Format yyyyMMdd-HHmmssfff) + ".log")
$missing = & python -B "$PSScriptRoot\compare-profile.py"
if ($LASTEXITCODE) { throw "Profile comparison failed" }
$missing | Set-Content -LiteralPath $report -Encoding UTF8
Get-Content $report
if (!$Install) { Write-Host "Comparison only. Review the report before running again with -Install."; return }
$backup = Join-Path $env:LOCALAPPDATA ("CodexBackups\profile-" + (Get-Date -Format yyyyMMdd-HHmmssfff))
New-Item -ItemType Directory -Path $backup | Out-Null
foreach ($name in "AGENTS.md", "RTK.md", "config.toml") {
    $target = Join-Path $homeCodex $name
    if (Test-Path -LiteralPath $target) {
        Copy-Item -LiteralPath $target -Destination $backup
    }
    Copy-Item -LiteralPath "$root\templates\$name" -Destination $target -Force
}
$configResult = & python -B "$PSScriptRoot\apply-portable-config.py" --apply
if ($LASTEXITCODE) { throw "Portable configuration update failed" }
$configResult | Tee-Object -FilePath $report -Append | Write-Output
$cli = (Get-Command codex.exe -ErrorAction Ignore).Source
if (!$cli) {
    $cli = Get-ChildItem "$env:LOCALAPPDATA\OpenAI\Codex\bin\*\codex.exe" -ErrorAction Ignore |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if ($cli) {
    $marketplaces = @(& $cli plugin marketplace list --json 2>$null | ConvertFrom-Json)
    if ($LASTEXITCODE) { $marketplaces = @() }
    foreach ($marketplace in @(@{ name="ponytail"; source="https://github.com/DietrichGebert/ponytail.git" }, @{ name="context-mode"; source="https://github.com/mksglu/context-mode.git" }, @{ name="unslop"; source="https://github.com/0design/unslop-skill.git" })) {
        if ($marketplaces.name -notcontains $marketplace.name) {
            & $cli plugin marketplace add $marketplace.source
            if ($LASTEXITCODE) { throw "Marketplace setup failed: $($marketplace.name)" }
        }
    }
}
foreach ($plugin in $profile.plugins | Where-Object { $_.enabled -and $_.name -in @("ponytail@ponytail", "context-mode@context-mode", "unslop@unslop") }) {
    $parts = $plugin.name -split "@", 2
    $cache = Join-Path $homeCodex "plugins\cache\$($parts[1])\$($parts[0])\$($plugin.version)"
    if (Test-Path $cache) { continue }
    if (!$cli) { Write-Warning "Open Codex and rerun to install $($plugin.name)"; continue }
    & $cli plugin add $plugin.name
    if ($LASTEXITCODE) { throw "Plugin install failed: $($plugin.name)" }
}
$skills = Get-Content "$root\manifests\skill-sources.json" -Raw | ConvertFrom-Json
foreach ($skill in $skills.verified) {
    if (Test-Path "$HOME\.agents\skills\$($skill.name)\SKILL.md") { continue }
    npx.cmd --yes skills add $skill.source --skill $skill.skill --agent codex --global --yes
    if ($LASTEXITCODE) { throw "Skill install failed: $($skill.name)" }
}
Write-Host "config.toml, hooks, permissions, trust, and unverified local skills were preserved. AGENTS.md and RTK.md were backed up, then updated."
Write-Host "Backup: $backup"
Write-Host ("Compare again with: python -B `"{0}`"" -f "$PSScriptRoot\compare-profile.py")

