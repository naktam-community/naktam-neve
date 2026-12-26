"""Check the build graph and exercise the packaged editor without host plugins/tools."""
import argparse
import json
import os
from pathlib import Path
import subprocess
import tempfile

ROOT = Path(__file__).resolve().parents[1]
parser = argparse.ArgumentParser()
parser.add_argument('--full', action='store_true', help='also build and run the large toolchain profile')
args = parser.parse_args()


def nk(*argv):
    return subprocess.check_output(['naktam', *argv], cwd=ROOT, text=True)


nk('check', '.')
graph = json.loads(nk('graph', '.'))
assert set(graph['outputs']) == {'init', 'default', 'full'}


def dependencies(output):
    ops = graph['nodes'][graph['outputs'][output]['Node']]['workspace']['operations']
    parts = next(op['arguments'][1] for op in ops if op['op'] == 'write')
    refs = [p['Output'] for p in parts if 'Output' in p]
    if output != 'init':
        refs.remove(graph['outputs']['init'])
    named = [p['Named'] for p in parts if 'Named' in p]
    for ref in named:
        assert graph['inputs'][ref['drv']['Input']]['Selected'] == ref
    return {r['Input'] for r in refs} | {r['drv']['Input'] for r in named}


base, full, init = map(dependencies, ('default', 'full', 'init'))
assert base < full and {'clangd', 'pyright', 'rustc', 'jdt'} <= full - base
assert {'luaLs', 'nixd', 'rg', 'fd', 'lazygit'} <= base
assert {'dap', 'cmp', 'telescope', 'theme', 'alpha'} <= init
assert len([k for k in init if k.startswith('parsers')]) == 24
assert set(graph['inputs']) == init | full
print(f'{len(graph["inputs"])} pinned inputs; shared init and distinct tool closures')

for output in (['full', 'default'] if args.full else ['default']):
    nk('build', '.', '--output', output)
    for case in ['dashboard', 'picker', 'oil', 'languages', 'debug', 'tests']:
        with tempfile.TemporaryDirectory() as tmp:
            project = Path(tmp) / 'project'
            project.mkdir()
            (project / '.luarc.json').write_text('{}')
            (project / 'sample.lua').write_text('local a={a=1}\n')
            env = dict(HOME=tmp, PATH='/no-host-tools', SHELL='/bin/sh', TERM='xterm-256color',
                       PROFILE=output, CASE=case, CHECK=str(ROOT / 'tests/check.lua'))
            result = subprocess.run([ROOT / 'result/bin/nvim', '--headless', '--cmd',
                                     'lua vim.schedule(function() dofile(vim.env.CHECK) end)'],
                                    cwd=project, env=env, capture_output=True, text=True, timeout=30)
            log = result.stdout + result.stderr
            assert result.returncode == 0 and 'PASS' in log and 'Error' not in log, (case, log)
            print(output, case, 'ok', flush=True)
