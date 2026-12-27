"""Build static OFL-licensed Unicode font subsets for the Scarlet minigames.
Run with Python 3.12 and fonttools==4.69.1, or using adjacent packages/.
"""
from pathlib import Path
import hashlib, os, sys, json
HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE / 'packages'))
from fontTools import subset
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.ttGlyphPen import TTGlyphPen

GAME = HERE.parents[1] / 'game'
OUT = GAME / 'fonts'
FONTDIR = Path(os.environ.get('WINDIR', 'C:/Windows')) / 'Fonts'
FAMILIES = [('Sans', 500), ('Serif', 700)]
OFL = (HERE/'LICENSE-OFL.txt').read_text(encoding='utf8')
assert 'SIL OPEN FONT LICENSE Version 1.1' in OFL and 'DEALINGS IN THE FONT SOFTWARE' in OFL
EXTRA = '《绯月蝶舞》微信抖音小游戏个人开发者侧边栏复访归航礼包每日签到从首页入口领奖领取已获得返回打开继续今日完成未明天再来活动提示暂停图标设置屏幕适配正在进入中按钮支持真机测试预览隐私政策与用户协议数据保护安全平台存档本地缓存账号登录授权未开启稍后再试请求失败成功载入退出选择免费重试观看激励视频广告奖励额外回声不足取消关闭超时访问网络连接异常无可用功能更新版本拒绝查看健康忠告抵制不良游戏盗版注意自我防护谨防受骗上当沉迷伤身合理安排时间享受生活实名认证未成年人版权素材法律声明本次仅限一次每关暂不可领取纸燕星槎二十关战斗成绩记录解锁说明开始前往体验引导返回主菜单显示画质高清关闭低配加载进度点击挑战练习装饰称号外观徽章称号印记贴纸印章手账补给收藏限定暂无内容黑曜潮线极速高速星河烟水云阙沧溟帮助说明微信公众平台按钮右上角胶囊触控滑动拖动倒计时'
EXTRA += '、。，“”‘’！？（）【】《》「」：；—…·±×÷≈≥≤←→↑↓△▽▲▼▶◀◂★☆□■◇◆○◎●〇〈〉／％＆＃＋－～　'
if (HERE/'extra.txt').exists():
    EXTRA += (HERE/'extra.txt').read_text('utf-8-sig')

def collect():
    paths = [p for p in GAME.rglob('*') if p.is_file() and p.suffix.lower() in
             ('.gd', '.json', '.tscn', '.tres', '.godot') and
             not any(d in ('.godot','addons','fonts') for d in p.relative_to(GAME).parts)]
    seen = set(range(32,127))
    for path in paths:
        raw = path.read_text('utf-8-sig')
        seen.update(map(ord, raw))
        if path.suffix.lower()=='.json':
            seen.update(map(ord,json.dumps(json.loads(raw),ensure_ascii=False)))
    seen = {x for x in seen if x>=32 and x!=0xfeff}
    return len(paths),seen,seen.union(map(ord,EXTRA))-{9,10,13,0xfeff}

def add_marker(f):
    # Noto SC doesn't include U+25C2. Draw the tiny current-selection marker.
    if 0x25c2 in f.getBestCmap(): return
    pen=TTGlyphPen(None)
    pen.moveTo((76,375)); pen.lineTo((575,648)); pen.lineTo((575,102)); pen.closePath()
    glyph='uni25C2'
    f['glyf'][glyph]=pen.glyph()
    f['hmtx'][glyph]=(680,76)
    for subtable in f['cmap'].tables:
        if subtable.isUnicode() and subtable.format in [4,12]:
            subtable.cmap[0x25c2]=glyph

def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()

def build(family,weight,chars):
    source=FONTDIR/('Noto'+family+'SC-VF.ttf')
    f=TTFont(source,recalcTimestamp=False)
    info=f['name']
    full,version,credit=(info.getDebugName(k) for k in [1,5,0])
    assert 'SIL Open Font License' in info.getDebugName(13)
    missing=chars-set(f.getBestCmap())-{0x25c2}
    if missing:
        raise ValueError(f'{family}: unsupported codepoints: {[(hex(i),chr(i))for i in sorted(missing)]}')
    opts=subset.Options()
    opts.layout_features=[]
    opts.hinting=False
    opts.name_IDs=[0,1,2,3,4,5,6,13,14]
    opts.drop_tables.extend(['vhea','vmtx','BASE','STAT','GDEF','GSUB','GPOS'])
    opts.notdef_outline=True
    sub=subset.Subsetter(options=opts)
    sub.populate(unicodes=chars)
    sub.subset(f)
    instantiateVariableFont(f,{'wght':weight},inplace=True)
    add_marker(f)
    new='Scarlet '+family
    post='Scarlet'+family
    names=f['name']
    names.names=[n for n in names.names if n.nameID in (0,5,13,14)]
    for k,v in {0:credit,1:new,2:'Regular',3:post+'-Regular-1.0',4:new,6:post+'-Regular'}.items():
        names.setName(v,k,3,1,0x409)
    f['head'].macStyle &= ~3
    f['OS/2'].fsSelection = (f['OS/2'].fsSelection & ~0x21) | 0x40
    f['OS/2'].usWeightClass=weight
    path=OUT/(post+'.ttf')
    f.save(path)
    f.close()
    return f'{new} (wght {weight}), subset derived from {full} ({version}).\n{credit}', {'file':source.name,'sha256':sha(source),'weight':weight}

def verify(family,chars):
    path=OUT/('Scarlet'+family+'.ttf')
    f=TTFont(path,lazy=False,checkChecksums=2)
    cmap=f.getBestCmap()
    missing=chars-set(cmap)
    assert not missing, f'{family} missing: '+''.join(map(chr,sorted(missing)))
    assert 'fvar' not in f and 'SIL Open Font License' in f['name'].getDebugName(13)
    empty=[chr(i) for i in chars if not chr(i).isspace() and not f['glyf'][cmap[i]].numberOfContours]
    assert not empty, repr(empty)
    info={'file':path.name,'size':path.stat().st_size,'sha256':sha(path),'mapped':len(cmap),
          'missing':0,'empty':0}
    f.close()
    print(info)
    return info

def main(check=False):
    n,actual,chars=collect()
    print(f'{n} source files, {len(actual)} required codepoints, {len(chars)} total with extras')
    if check:
        for family,_ in FAMILIES: verify(family,chars)
        return
    meta={'count':n,'required':len(actual),'total':len(chars),'sources':[],'subsets':[]}
    credits=[]
    for family,weight in FAMILIES:
        credit,src=build(family,weight,chars)
        credits.append(credit);meta['sources'].append(src)
        meta['subsets'].append(verify(family,chars))
    note='Static subsets with a custom U+25C2 selection marker. These fonts are also licensed under SIL OFL 1.1.'
    (OUT/'OFL.txt').write_text('\n\n'.join([*credits,note,OFL]),encoding='utf8',newline='\n')
    (HERE/'coverage.json').write_text(json.dumps(meta,ensure_ascii=False,indent=2)+'\n',encoding='utf8')
    (HERE/'characters.txt').write_text(''.join(map(chr,sorted(chars))),encoding='utf8')
if __name__=='__main__':
    main('--check' in sys.argv)

