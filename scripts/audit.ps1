$ErrorActionPreference="Stop"
$env:Path+=";$env:ProgramFiles\GitHub CLI;$HOME\.codex\tools\bin"
"PowerShell $($PSVersionTable.PSVersion)"
foreach($app in "git.exe","gh.exe","python.exe","node.exe","npm.cmd","rtk.exe","codex.exe"){
    $cmd=Get-Command $app -ErrorAction Ignore
    if(!$cmd -or ($app -eq 'python.exe' -and $cmd.Source -match 'WindowsApps')){"Missing in PATH: $app";continue}
    & $app --version | Select-Object -First 1
}
if(Get-Command gh.exe -ErrorAction Ignore){
    gh auth status --hostname github.com *> $null
    "GitHub login: $($LASTEXITCODE -eq 0)"
}
$d="$HOME\.codex"
foreach($item in Get-Content "$PSScriptRoot\..\manifests\plugins-pinned.json" -Raw | ConvertFrom-Json){
    $name=$item.name
    "$name $($item.version) present: $(Test-Path "$d\plugins\cache\$name\$name\$($item.version)")"
}
if(Test-Path "$d\hooks.json"){
    $events=(Get-Content "$d\hooks.json" -Raw -Encoding UTF8 | ConvertFrom-Json).hooks
    $events.psobject.Properties | ForEach-Object {"$($_.Name) groups: $($_.Value.Count)"}
}
foreach($file in "AGENTS.md","config.toml","tools\context-mode-launcher.cjs","skills\seo\.venv\Scripts\python.exe","tools\npm\node_modules\task-master-ai\dist\mcp-server.js","context-tools\node_modules\@upstash\context7-mcp\dist\index.js"){
    "$file present: $(Test-Path "$d\$file")"
}
