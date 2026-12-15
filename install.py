#!/usr/bin/env python3
"""Build an isolated home tree, then optionally deploy it with a backup."""
import argparse, json, os, pwd, re, shutil, subprocess, tempfile
from pathlib import Path

root = Path(__file__).resolve().parent
home = Path.home()
shell = Path('.config/quickshell/caelestia')
base = Path('/etc/xdg/quickshell/caelestia')
user = pwd.getpwuid(os.getuid()).pw_name
parser = argparse.ArgumentParser()
mode = parser.add_mutually_exclusive_group(required=True)
mode.add_argument('--check', action='store_true')
mode.add_argument('--install', action='store_true')
mode.add_argument('--stage', type=Path)
parser.add_argument('--name', default=user)
args = parser.parse_args()
if not (base/'shell.qml').is_file():
    parser.error('Instale caelestia-shell antes de continuar.')
if not re.fullmatch(r'/[a-zA-Z0-9_./-]+', str(home)):
    parser.error('O caminho HOME precisa ser simples, sem espaços.')
if args.install and os.geteuid()==0:
    parser.error('Instale como usuário comum.')
if args.stage and args.stage.exists():
    parser.error('Escolha um diretório novo.')

def build(out):
    shutil.copytree(base, out/shell)
    shutil.copytree(root/'home', out, dirs_exist_ok=True)
    for src in (root/'home').rglob('*'):
        if not src.is_file() or src.suffix in ('.png','.mp4'):
            continue
        dest = out/src.relative_to(root/'home')
        text = src.read_text().replace('@HOME@',str(home)).replace('@USER@',user)
        dest.write_text(text.replace('"@NAME@"',json.dumps(args.name,ensure_ascii=False)))
    bin = out/'.local/bin'
    subprocess.run(['cc','-O2',root/'src/idle-spectrum.c','-o',bin/'ice-spectrum','-lpulse-simple','-lfftw3','-lm'],check=True)
    shutil.copytree(root/'src/fetch',out/'build')
    subprocess.run(['make','-C',out/'build','fetch'],check=True)
    shutil.move(out/'build/fetch',bin/'fetch')
    shutil.rmtree(out/'build')
    json.loads((out/'.config/caelestia/shell.json').read_text())
    for p in [bin/'ice-opacity',bin/'ice-login-audio',bin/'img']:
        compile(p.read_text(),str(p),'exec')
    for name,count in [('shutdown',95),('reboot',50),('suspend',50),('tile',120)]:
        folders = [root/'system/ice-tiles'] if name=='tile' else [out/shell/'energy', root/'system/arch-ice/energy']
        for folder in folders:
            for i in range(count):
                if not (folder/f'{name}-{i}.png').is_file():
                    raise FileNotFoundError(f'{folder}/{name}-{i}.png')
    print('Compilação, configuração e quadros verificados.')

def deploy(out):
    backup = home/'.local/state/chico-ice'
    backup.mkdir(parents=True,exist_ok=True)
    backup = Path(tempfile.mkdtemp(prefix='backup-',dir=backup))
    print('Backup:',backup)
    entries = [p.relative_to(out) for p in out.rglob('*') if p.is_file() and out/shell not in p.parents]+[shell]
    for rel in entries:
        target = home/rel
        if not target.parent.resolve().is_relative_to(home.resolve()):
            raise RuntimeError(f'Destino fora da pasta pessoal: {target}')
    for rel in entries:
        target = home/rel
        target.parent.mkdir(parents=True,exist_ok=True)
        if target.exists() or target.is_symlink():
            (backup/rel).parent.mkdir(parents=True,exist_ok=True)
            shutil.move(target,backup/rel)
        shutil.move(out/rel,target)
    for folder in ('Login','Main'):
        (home/'Músicas/Midea'/folder).mkdir(parents=True,exist_ok=True)
    print('Desktop instalado. Siga a seção Ativação do README.')

with tempfile.TemporaryDirectory() as tmp:
    out = Path(tmp)/'home'
    build(out)
    if args.stage:
        shutil.copytree(out,args.stage)
    if args.install:
        deploy(out)
