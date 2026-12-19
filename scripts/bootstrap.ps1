param([string]$Bundle,[switch]$CheckOnly)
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
function ProfileStep {
    & $python -B -X utf8 "$root\scripts\profile.py" @args
    if($LASTEXITCODE){throw "Profile step failed. Inspect differences before retry."}
}
function SetupTools {
    $d=Join-Path $HOME ".codex"
    $cli=(Get-Command codex.exe -ErrorAction Ignore).Source
    if(!$cli){
        $cli=Get-ChildItem "$env:LOCALAPPDATA\OpenAI\Codex\bin\*\codex.exe" -ErrorAction Ignore | Sort-Object LastWriteTime -Descending | Select-Object -First 1 -ExpandProperty FullName
    }
    foreach($row in (Get-Content "$root\manifests\plugins-pinned.json" -Raw | ConvertFrom-Json)){
        $name=$row.name
        $cache="$d\plugins\cache\$name\$name"
        if(Test-Path "$cache\$($row.version)"){Note "Found $name $($row.version)"; continue}
        if(Test-Path $cache){Note "REVIEW version conflict $name"; continue}
        if(!$cli){Note "Launch Codex, then rerun for $name";continue}
        $marketplaceArgs=@("plugin","marketplace","add",$row.source)
        if($row.commit){$marketplaceArgs+=@("--ref",$row.commit)}
        & $cli @marketplaceArgs
        if($LASTEXITCODE){Note "Review marketplace $name";continue}
        & $cli plugin add "$name@$name"
        if($LASTEXITCODE){Note "Review plugin $name"}
    }
    foreach($pair in @(@("context-tools","@upstash/context7-mcp","4.9.9"),@("tools\npm","task-master-ai","0.43.1"))){
        $prefix=Join-Path $d $pair[0]
        if(!(Test-Path "$prefix\node_modules\$($pair[1])")){
            if(Test-Path $prefix){Note "Review existing $($pair[0])";continue}
            npm.cmd install --prefix $prefix --ignore-scripts --no-audit --no-fund --save-exact "$($pair[1])@$($pair[2])" --registry=https://registry.npmjs.org
            if($LASTEXITCODE){Note "Dependency failed $($pair[1])"}
        }
    }
    $canon="$d\plugins\data\unslop\deps-1.0.3"
    if(!(Test-Path "$canon\node_modules")){
        npm.cmd ci --prefix $canon --ignore-scripts --no-audit --no-fund
        if($LASTEXITCODE){Note "Check Unslop dependencies"}
    }
    $seo="$d\skills\seo"
    if(!(Test-Path "$seo\.venv")){
        & $python -m venv "$seo\.venv"
        if(!$LASTEXITCODE){
            & "$seo\.venv\Scripts\python.exe" -m pip install --only-binary=:all: -r "$seo\requirements-core.txt"
            if($LASTEXITCODE){Note "Check SEO requirements"}
        }
    }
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
        if($python -and (Test-Path "$root\scripts\profile.py")){ProfileStep verify}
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
    if(!$Bundle){$Bundle=Join-Path $PSScriptRoot "skills-windows.zip"}
    if(!(Test-Path -LiteralPath $Bundle)){$Bundle=Join-Path (Split-Path $root) "skills-windows.zip"}
    if(!(Test-Path -LiteralPath $Bundle)){throw "Place skills-windows.zip beside bootstrap.ps1"}
    ProfileStep backup
    ProfileStep install $Bundle
    foreach($item in @(@("user.name",$account.login),@("user.email","$($account.id)+$($account.login)@users.noreply.github.com"),@("pull.ff","only"))){
        git config --global --get $item[0] *> $null
        if($LASTEXITCODE -eq 1){git config --global $item[0] $item[1]; if($LASTEXITCODE){throw "Git configuration failed"}}
    }
    SetupTools
    ProfileStep configure
    ProfileStep verify
    & "$root\scripts\audit.ps1" | ForEach-Object {Note "$_"}
    Note "Profile verified. Check plugins, hooks and sign-in after restart."
} catch {Note "STOP. Inspect the error in this terminal.";throw}
finally {Write-Host "Report: $report"}
