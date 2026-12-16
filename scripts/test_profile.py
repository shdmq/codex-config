import sys,json,os
from pathlib import Path
from profile import backup,restore,inspect,configure,digest,manifest,repo
base=Path(sys.argv[1]).resolve()
assert not base.exists() and not base.is_relative_to(repo)
base.mkdir(parents=True)
home=base/'Тест One'
store=base/'private'
d=home/'.codex'
d.mkdir(parents=True)
cfg=d/'config.toml'
cfg.write_text('[features]\nmemories=true\n')
snap=backup(home,store)
cfg.write_text('model="test"')
restore(home,store,snap)
assert cfg.read_text()=='[features]\nmemories=true\n'
(d/'models_cache.json').write_text(json.dumps({'models':[{'slug':'gpt-6.3-astra','visibility':'list','supported_reasoning_levels':[{'effort':'medium'}]}]}))
bundle=Path(sys.argv[2])
assert not inspect(home,bundle)
configure(home,'node')
assert 'memories=true' in cfg.read_text() and 'medium' in cfg.read_text()
assert home.as_posix() in (d/'AGENTS.md').read_text('utf8')
assert 'PreToolUse' in json.loads((d/'hooks.json').read_text('utf8'))['hooks']
before=[digest((d/n).read_bytes()) for n in ('AGENTS.md','hooks.json','config.toml')]
assert not inspect(home,bundle)
configure(home,'node')
assert before==[digest((d/n).read_bytes()) for n in ('AGENTS.md','hooks.json','config.toml')]
(d/'RTK.md').write_text('custom')
assert inspect(home,bundle)==['.codex/RTK.md'] and (d/'RTK.md').read_text()=='custom'
try:
    inspect(home,cfg)
except ValueError:pass
else:raise AssertionError('Bad archive accepted')
print('PASS backup, restore, install, paths, replay, conflict, damaged input')
