"""Windows profile. Never read or copy credentials, session files or trust stores."""
import argparse, hashlib, json, os, re, shutil, sys, tomllib, zipfile
from pathlib import Path
from datetime import datetime

repo = Path(__file__).resolve().parents[1]
manifest = json.loads((repo/'manifests/bundle.json').read_text('utf8'))
files = ['.codex/AGENTS.md','.codex/hooks.json','.codex/config.toml','.gitconfig']
def digest(b):
    return hashlib.sha256(b).hexdigest()

def backup(home,store):
    dest = store/datetime.now().strftime('%Y%m%d-%H%M%S-%f')
    dest.mkdir(parents=True)
    hashes = {}
    for key in files:
        p = home/key
        if p.is_file():
            q = dest/key
            q.parent.mkdir(exist_ok=True)
            shutil.copyfile(p,q)
            hashes[key] = digest(q.read_bytes())
            if hashes[key] != digest(p.read_bytes()):
                raise ValueError('Concurrent edit')
    (dest/'checksums.json').write_text(json.dumps(hashes))
    print('Local backup',dest)
    return dest

def put(p,b):
    if p.exists() and p.read_bytes()==b:
        return
    p.parent.mkdir(parents=True,exist_ok=True)
    tmp=p.with_name(p.name+'.'+os.urandom(8).hex())
    with tmp.open('xb') as f:
        f.write(b)
    os.replace(tmp,p)

def restore(home,store,src):
    if src.resolve().parent!=store.resolve():
        raise ValueError('Select local snapshot')
    hashes=json.loads((src/'checksums.json').read_text())
    payload={k:(src/k).read_bytes() for k in files if k in hashes}
    if not payload or {k:digest(b) for k,b in payload.items()}!=hashes:
        raise ValueError('Invalid snapshot')
    backup(home,store)
    for k,b in payload.items():
        put(home/k,b)

def inspect(home,archive=None):
    problems=[]
    if archive:
        if digest(archive.read_bytes())!=manifest['sha256']:
            raise ValueError('Different bundle. No installation.')
        with zipfile.ZipFile(archive) as z:
            conflicts=[]
            for n in z.namelist():
                if n not in manifest['single'] and not any(n.startswith(k+'/') for k in manifest['trees']):
                    raise ValueError('Outside allowlist')
                p=home/n
                if not p.resolve().is_relative_to(home.resolve()) or ':' in n or '..' in n:
                    raise ValueError('Unsafe destination')
                if p.exists() and (not p.is_file() or p.read_bytes()!=z.read(n)):
                    conflicts.append(n)
            if conflicts:
                print('Existing differences retained:',len(conflicts))
                return conflicts
            for n in z.namelist():
                p=home/n
                if not p.exists():
                    p.parent.mkdir(parents=True,exist_ok=True)
                    with p.open('xb') as f:
                        f.write(z.read(n))
    for k,v in manifest['single'].items():
        p=home/k
        if not p.is_file() or digest(p.read_bytes())!=v:
            problems.append(k)
    for k,v in manifest['trees'].items():
        tree={}
        for path,dirs,names in os.walk(home/k):
            dirs[:]=[n for n in dirs if n not in {'.git','.venv','output','__pycache__','.seo-cache','node_modules','extensions'}]
            for name in names:
                p=Path(path)/name
                if k=='.codex/agents' and not p.name.startswith('seo-'):
                    continue
                tree[p.relative_to(home).as_posix()]=digest(p.read_bytes())
        if digest(''.join(n+':'+tree[n]+'\n' for n in sorted(tree)).encode())!=v:
            problems.append(k)
    print('Missing or changed:',problems)
    return problems

def configure(home,node):
    d=home/'.codex'
    f=d/'AGENTS.md'
    rules=(repo/'templates/AGENTS.md.in').read_text('utf8').replace('{{HOME}}',home.as_posix())
    if not f.exists():
        put(f,rules.encode())
    elif f.read_text('utf-8-sig').strip()!=rules.strip():
        print('REVIEW existing AGENTS.md retained')
    cfg=d/'config.toml'
    text=cfg.read_text('utf-8-sig') if cfg.exists() else ''
    c=tomllib.loads(text)
    new=''
    cache=d/'models_cache.json'
    if cache.exists() and 'model' not in c and 'model_reasoning_effort' not in c:
        for model in json.loads(cache.read_text('utf8'))['models']:
            if model['slug']=='gpt-6.3-astra' and model.get('visibility')=='list' and any(x['effort']=='medium' for x in model['supported_reasoning_levels']):
                new='model = "gpt-6.3-astra"\nmodel_reasoning_effort = "medium"\n'
                break
    text=new+text
    for name,script in {'context7':'context-tools/node_modules/@upstash/context7-mcp/dist/index.js','task-master-ai':'tools/npm/node_modules/task-master-ai/dist/mcp-server.js','context-mode':'tools/context-mode-launcher.cjs'}.items():
        if name in c.get('mcp_servers',{}) or not (d/script).is_file():
            continue
        if name=='context-mode' and not list((d/'plugins/cache/context-mode/context-mode').glob('*/server.mjs')):
            continue
        text+='\n[mcp_servers.'+name+']\ncommand = '+json.dumps(node,ensure_ascii=False)+'\nargs = '+json.dumps([(d/script).as_posix()],ensure_ascii=False)+'\n'
        if name=='task-master-ai':
            text+='env = { TASK_MASTER_TOOLS = "core" }\n'
    tomllib.loads(text)
    if not cfg.exists() or text!=cfg.read_text('utf-8-sig'):
        put(cfg,text.encode())
    hooks=d/'hooks.json'
    if hooks.exists():
        json.loads(hooks.read_text('utf-8-sig'))
        print('Existing hooks retained. Compare via Codex /hooks.')
        return
    def command(path,opts):
        return {'type':'command','command':'"'+(home/path).as_posix()+'" '+opts}
    ui={'hooks':[command('.agents/skills/impeccable/scripts/impeccable.cmd','hook')]}
    post=[dict(ui,matcher='Edit|Write|apply_patch')]
    py='.codex/skills/seo/.venv/Scripts/python.exe'
    if (home/py).exists():
        post.append({'matcher':'^apply_patch$','hooks':[command(py,'-X utf8 -B "'+(d/'skills/seo/hooks/seo-post-edit.py').as_posix()+'"')]})
    events={'PreToolUse':[{'matcher':'Bash','hooks':[command('.codex/tools/bin/rtk.exe','hook codex')]}],'PostToolUse':post,'Stop':[ui]}
    put(hooks,json.dumps({'hooks':events},ensure_ascii=False,indent=2).encode())
    print('Review new hooks in Codex before activation.')

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument('action',choices=['backup','restore','verify','install','configure'])
    parser.add_argument('path',nargs='?')
    args=parser.parse_args()
    home=Path.home()
    store=Path(os.environ['LOCALAPPDATA'])/'CodexBackups'
    if args.action=='restore':
        restore(home,store,Path(args.path))
    elif args.action=='backup':
        backup(home,store)
    else:
        errors=inspect(home,Path(args.path) if args.action=='install' else None)
        if errors:
            sys.exit(2)
        if args.action=='configure':
            backup(home,store)
            configure(home,shutil.which('node') or 'node')
if __name__=='__main__':
    main()
