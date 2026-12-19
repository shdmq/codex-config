param([switch]$CheckOnly)
$ErrorActionPreference="Stop"
$report=Join-Path $env:LOCALAPPDATA ("Codex-setup-"+(Get-Date -Format yyyyMMdd-HHmmssfff)+".log")
function Note([string]$message){$message | Tee-Object -FilePath $report -Append}
function RefreshTools {
    $env:Path+=";"+[Environment]::GetEnvironmentVariable("Path","Machine")+";"+[Environment]::GetEnvironmentVariable("Path","User")
}
function InstallTool($app,$id){
    if(Get-Command $app -ErrorAction Ignore){Note "Found $app";return}
    Note "Missing $app"
    if($CheckOnly){return}
    winget install --id $id --exact --source winget
    RefreshTools
    if(!(Get-Command $app -ErrorAction Ignore)){throw "Restart terminal and check $id"}
}
try {
    RefreshTools
    InstallTool git.exe Git.Git
    InstallTool gh.exe GitHub.cli
    InstallTool node.exe OpenJS.NodeJS.LTS
    $python=(Get-Command python.exe -All -ErrorAction Ignore | Where-Object Source -NotMatch 'WindowsApps' | Select-Object -First 1).Source
    if($python){& $python -c "import tomllib" 2>$null; if($LASTEXITCODE){$python=$null}}
    if(!$python -and !$CheckOnly){
        winget install --id Python.Python.3.12 --exact --source winget
        RefreshTools
        $python=(Get-Command python.exe -All | Where-Object Source -Match 'Python312' | Select-Object -First 1).Source
        if(!$python){throw "Python 3.11+ required"}
    }
    if(!$CheckOnly -and !(Test-Path "$env:LOCALAPPDATA\OpenAI\Codex\bin\*\codex.exe") -and !(Get-Command codex.exe -ErrorAction Ignore)){
        winget install --id 9PLM9XGG6VKS --source msstore
        Note "Open desktop app, sign in and rerun if necessary"
    }
    $root=Split-Path $PSScriptRoot
    if($CheckOnly){
        if($python -and (Test-Path "$root\scripts\compare-profile.py")){
            & $python -B "$root\scripts\compare-profile.py"
            if($LASTEXITCODE){throw "Profile comparison failed"}
        }
        Note "Read-only preflight completed"
        return
    }
    $snapshot=Join-Path $env:LOCALAPPDATA ("CodexBackups\login-"+[guid]::NewGuid())
    New-Item -ItemType Directory -Path $snapshot | Out-Null
    foreach($path in @("$HOME\.gitconfig","$env:APPDATA\GitHub CLI\config.yml","$env:APPDATA\GitHub CLI\hosts.yml")){
        if(Test-Path -LiteralPath $path){Copy-Item -LiteralPath $path -Destination $snapshot}
    }
    gh auth status --hostname github.com *> $null
    if($LASTEXITCODE){
        gh auth login --hostname github.com --web --git-protocol https --skip-ssh-key
        if($LASTEXITCODE){throw "GitHub login required"}
    }
    $account=gh api user | ConvertFrom-Json
    if($account.login -ne "shdmq"){throw "Wrong GitHub account"}
    if((gh repo view shdmq/codex-config --json visibility --jq .visibility) -ne "PRIVATE"){throw "Private repo required"}
    $url="https://github.com/shdmq/codex-config.git"
    if(!(Test-Path "$root\.git") -or !(Test-Path "$root\scripts\profile.py")){
        $root=Join-Path $HOME "codex-config"
        if(!(Test-Path $root)){
            git -c credential.helper= -c "credential.helper=!gh auth git-credential" clone $url $root
            if($LASTEXITCODE){throw "Clone failed"}
        }
    }
    if((git -C $root remote get-url origin) -ne $url){throw "Verify origin"}
    $changes=git -C $root status --porcelain
    if($LASTEXITCODE -or $changes){throw "Inspect local changes"}
    & $python -B "$root\scripts\check.py"
    if($LASTEXITCODE){throw "Portable files check failed"}
    foreach($item in @(@("user.name",$account.login),@("user.email","$($account.id)+$($account.login)@users.noreply.github.com"),@("pull.ff","only"))){
        git config --global --get $item[0] *> $null
        if($LASTEXITCODE -eq 1){git config --global $item[0] $item[1]; if($LASTEXITCODE){throw "Git configuration failed"}}
    }
    & "$root\scripts\restore-profile.ps1" -Install
    if($LASTEXITCODE){throw "Profile restore failed"}
    & "$root\scripts\audit.ps1" | ForEach-Object {Note "$_"}
    Note "Profile verified. Check plugins, hooks and sign-in after restart."
} catch {Note "STOP. Inspect the error in this terminal.";throw}
finally {Write-Host "Report: $report"}

