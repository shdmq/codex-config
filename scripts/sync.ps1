param([ValidateSet("Start","Send")][string]$Action="Start",[string]$Project=".",[switch]$Reviewed)
$ErrorActionPreference="Stop"
function RunGit {
    $out = & git @args
    if($LASTEXITCODE){throw "Git operation failed. Inspect git status."}
    $out
}
Push-Location -LiteralPath $Project
try {
    $root=RunGit rev-parse --show-toplevel
    Set-Location -LiteralPath $root
    $branch=RunGit symbolic-ref --short HEAD
    if(RunGit status --porcelain --untracked-files=normal){throw "Local changes. Review and commit explicitly first."}
    foreach($state in "MERGE_HEAD","CHERRY_PICK_HEAD","REVERT_HEAD","rebase-apply","rebase-merge","sequencer","BISECT_LOG"){
        if(Test-Path -LiteralPath (RunGit rev-parse --git-path $state)){throw "Git operation in progress"}
    }
    $url=RunGit remote get-url origin
    if($url -notmatch '^https://github\.com/([a-z0-9-]+/[\w.-]+?)(?:\.git)?$'){throw "Expected HTTPS GitHub origin"}
    $slug=$Matches[1]
    if((RunGit remote get-url --push --all origin) -ne $url -or @(RunGit remote get-url --push --all origin).Count -ne 1){throw "Push URL differs"}
    if(-not (Get-Command gh.exe -ErrorAction Ignore)){$env:Path+=";$env:ProgramFiles\GitHub CLI"}
    $info=gh repo view $slug --json visibility,defaultBranchRef,nameWithOwner | ConvertFrom-Json
    if($LASTEXITCODE -or $info.visibility -ne "PRIVATE" -or $info.nameWithOwner -ne $slug){throw "Private repository not confirmed"}
    RunGit fetch --no-tags origin
    $remote="refs/remotes/origin/$branch"
    git show-ref --verify --quiet $remote
    $exists=$LASTEXITCODE -eq 0
    if($Action -eq "Start"){
        if(!$exists){throw "No matching remote branch. Check branch name."}
        RunGit merge --ff-only $remote
        if(Test-Path STATUS.md){Get-Content STATUS.md -Encoding UTF8}
    }else{
        if(!$Reviewed -or !$info.defaultBranchRef.name -or $branch -in @("main","master",$info.defaultBranchRef.name)){throw "Use -Reviewed on a tested work branch only"}
        if($exists){
            git merge-base --is-ancestor $remote HEAD
            if($LASTEXITCODE){throw "Remote moved. Review differences first."}
        }
        RunGit push --no-follow-tags -u origin "HEAD:refs/heads/$branch"
    }
    RunGit status --short --branch
} finally {Pop-Location}
