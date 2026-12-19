"""Offline check of the reviewed portable tree. Run before staging."""
from pathlib import Path
import json,re,subprocess
root=Path(__file__).resolve().parents[1]
allowed=set("""
.gitignore README.md STATUS.md AGENTS.md docs/workflow.md docs/inventory.md docs/profile-reconciliation.md docs/current-profile.md
audit/current-profile.json
manifests/bundle.json manifests/plugins.json manifests/skills.json manifests/plugins-pinned.json
manifests/skill-sources.json
scripts/bootstrap.ps1 scripts/audit.ps1 scripts/sync.ps1 scripts/profile.py scripts/test_profile.py scripts/check.py
scripts/compare-profile.py scripts/restore-profile.ps1 scripts/apply-portable-config.py
templates/AGENTS.md templates/ABOUT_ME.md templates/RTK.md templates/config.portable.toml
templates/AGENTS.md.in templates/project/AGENTS.md templates/project/README.md templates/project/STATUS.md templates/project/.gitignore
""".split())
pattern=re.compile(r'(?i)[a-z]:[\\/]+users[\\/]|[a-z]:[\\/]+chatgpt[\\/]|/home/[\w.-]+/|/Users/[\w.-]+/|gh[pousr]_[\w-]{25,}|github_pat_[\w-]{30,}|\bsk-[\w-]{32,}|\bAKIA[A-Z0-9]{16}\b|-----BEGIN [\w ]*PRIVATE KEY|https?://[^/\s:]+:[^/\s@]+@|(?:api_key|password|access_token|secret|token)\s*[:=]\s*["\x27]?[A-Za-z0-9_+-]{14,}')
def check():
    if (root/'.git').exists():
        tracked=subprocess.check_output(['git','ls-files','-z'],cwd=root).decode().split('\0')
        if set(filter(None,tracked))-allowed:
            raise ValueError('Unexpected index entries')
    for n in sorted(allowed):
        p=root/n
        if not p.is_file() or p.is_symlink() or not p.resolve().is_relative_to(root) or p.stat().st_size>200000:
            raise ValueError(n)
        s=p.read_text('utf-8-sig')
        if pattern.search(s) or '\0' in s:
            raise ValueError('Review '+n)
        if p.suffix=='.json':
            json.loads(s)
        if p.suffix=='.py':
            compile(s,n,'exec')
    skills=json.loads((root/'manifests/skills.json').read_text('utf8'))['local']
    if len(set(skills))!=len(skills) or not {'impeccable','design-taste-frontend','ui-ux-pro-max'}<=set(skills):
        raise ValueError('Skill catalogue')
    if not pattern.search('ghp_'+'a'*36):
        raise ValueError('Scanner self-test')
    print('PASS',len(allowed),'files,',len(skills),'local skills')
if __name__=='__main__':
    check()

