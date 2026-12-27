"""Reproducible local builds. Requires standard Godot 4.7.2 + Python >=3.9."""
import argparse,datetime,hashlib,json,os,re,shutil,subprocess,sys,zipfile,tempfile
from pathlib import Path
root=Path(__file__).resolve().parent.parent
platforms=('wechat','douyin')
cfg=json.loads((root/'settings.json').read_text('utf-8-sig'))
def write(path,text):
    path.write_bytes(text.encode('utf8'))
def tweak(file,old,new):
    s=file.read_text(encoding='utf8')
    assert s.count(old)==1,old
    write(file,s.replace(old,new))
def install(archive,sha,dest):
    p=root/'sdk'/archive
    assert hashlib.sha256(p.read_bytes()).hexdigest()==sha,archive
    with zipfile.ZipFile(p) as z:
        for n in z.namelist():
            assert (dest/n).resolve().is_relative_to(dest.resolve())
        z.extractall(dest)
def run(args):
    p=subprocess.run([str(godot),'--headless','--path',str(game)]+args,env=env,capture_output=True,timeout=240)
    out=p.stdout.decode('utf8','replace')
    err=p.stderr.decode('utf8','replace')
    print(out,flush=True)
    if err:print(err,file=sys.stderr,flush=True)
    if p.returncode or 'SCRIPT ERROR' in err or 'ERROR:' in err:raise RuntimeError(str(args))
    return out
def verify(plat,base):
    config=json.loads((base/'game.json').read_text('utf8'))
    assert config['deviceOrientation']=='portrait'
    field='subpackages' if plat=='wechat' else 'subPackages'
    assert 'engine' in [s['name'] for s in config[field]]
    assert json.loads((base/'project.config.json').read_text('utf8'))['appid']==cfg[plat]['appid']
    assert 'ScarletHost' in (base/'game.js').read_text('utf8')
    with zipfile.ZipFile(base/'engine/godot.zip') as z:
        assert z.testzip() is None
        for asset in ['project.binary','data/chapter.json','fonts/OFL.txt','main.tscn','moon/overdrive.gd','moon/mini_service.gd','fonts/ScarletSerif.ttf','fonts/ScarletSans.ttf','battle_art.gd']:
            assert any(n==asset or n.startswith(asset+'.') for n in z.namelist()),asset
        assert not any(n.startswith(('tests/','addons/')) for n in z.namelist())
    files=[f for f in base.rglob('*') if f.is_file()]
    total=sum(p.stat().st_size for p in files)
    main=sum(p.stat().st_size for p in files if p.relative_to(base).parts[0] not in ('engine','subpacks'))
    assert main<=4_000_000 and total<=20_000_000
    print(plat,'base_bytes',main,'total_bytes',total,'appid_set',bool(cfg[plat]['appid']))
ap=argparse.ArgumentParser()
ap.add_argument('--godot',default=os.environ.get('GODOT_EXE',str(root.parent/'GhostHive_Overdrive/runtime/godot.exe')))
ap.add_argument('--output',default=str(root/('build-'+datetime.datetime.now().strftime('%Y%m%d-%H%M%S'))))
args=ap.parse_args()
godot=Path(args.godot).absolute()
if not godot.is_file():sys.exit('Godot not found: '+str(godot))
outdir=Path(args.output).resolve()
if not outdir.is_relative_to(root) or outdir==root or outdir.exists():
    sys.exit('Choose a NEW output directory below '+str(root))
for plat in platforms:
    for key in ('appid','rewardedId'):
        if not re.fullmatch('[A-Za-z0-9_-]{0,128}',cfg[plat][key]):sys.exit('Invalid '+plat+' '+key)
scratch=root/'build-cache'
scratch.mkdir(exist_ok=True)
work=Path(tempfile.mkdtemp(prefix='export-',dir=scratch))
print('stage',work,flush=True)
game=work/'game'
shutil.copytree(root/'game',game,ignore=shutil.ignore_patterns('.godot','addons'))
install('plugin.zip','66e8a1e2bd0992e96da2fa81b3d335c1be92243cbd14dae65182634355573e9b',game)
plugin=game/'addons/godot_mini_game'
install('template.zip','19e4c1471f2b6001699b91194e1f4ed97a01fc1f74908250e9648bbaffcdf0d4',plugin/'engine')
(game/'addons/.gdignore').touch()
templates=plugin/'templates'
for plat in platforms:
    entry=templates/plat/'game.js'
    extra=('const scarlet = require("./scarlet-host.js").install(_api, "'+plat+'", require("./scarlet-settings.js"));\n'
           'PlatformRuntime.global.__adapter.window.ScarletHost = scarlet;\n')
    tweak(entry,'function checkUpdate() {',extra+'\nfunction checkUpdate() {')
    tweak(templates/plat/'project.config.json.template','"urlCheck": false','"urlCheck": true')
# Use the player's own swallow illustration on a plain ink-colored field.
loader=templates/'common/js/loader.js'
tweak(loader,'iconWidth: 128','iconWidth: 80')
tweak(loader,'iconHeight: 128','iconHeight: 140')
tweak(loader,'backgroundColor: "#282c34"','backgroundColor: "#112522"')
tweak(loader,'if (this.bgImage.complete) ctx.drawImage(this.bgImage, 0, 0, w, h);','')
code=loader.read_text(encoding='utf8')
start=code.index('    const barW =')
end=code.index('    this._blit();',start)
write(loader,code[:start]+'''    ctx.textAlign = "center";
    ctx.fillStyle = "#f4ebd6";
    ctx.font = "bold 27px serif";
    ctx.fillText("绯月蝶舞", w / 2, h * 0.59);
    ctx.fillStyle = "#acd7c8";
    ctx.font = "14px sans-serif";
    ctx.fillText("正在展开画卷", w / 2, h * 0.68);
'''+code[end:])
env=dict(os.environ)
user=work/'appdata'
user.mkdir()
env['APPDATA']=str(user)
for plat in platforms:env['SCARLET_'+plat.upper()]=cfg[plat]['appid']
shutil.copyfile(root/'tools/export.gd',work/'export.gd')
run(['--quiet','--import'])
# During the editor-only export the mobile font is already imported.
tweak(game/'project.godot','theme/custom_font.web=','theme/custom_font=')
run(['--script','../export.gd','--',''+(work/'export').as_posix()])
bundle=work/'result'
for plat in platforms:
    target=bundle/plat
    # The two distribution folders are the editable host sources. Do not replace
    # the fixed device boot, native advertising or social logic with the SDK demo.
    shutil.copytree(root/plat,target,ignore=shutil.ignore_patterns('project.private.config.json','.godot-mini-game-export.json'))
    config=target/'project.config.json'
    project=json.loads(config.read_text('utf8'))
    if project['appid']!=cfg[plat]['appid']:
        project['appid']=cfg[plat]['appid']
        write(config,json.dumps(project,ensure_ascii=False,indent=2))
    write(target/'scarlet-settings.js','module.exports = '+json.dumps({'rewardedId':cfg[plat]['rewardedId']})+';\n')
    shutil.copyfile(work/'export'/plat/'engine/godot.zip',target/'engine/godot.zip')
    verify(plat,target)
bundle.rename(outdir)
print('Ready:',outdir)

