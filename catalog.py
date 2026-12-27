import timeline as t,re,csv,json,html
from pathlib import Path
from collections import defaultdict
t.b=Path('chain/updated.tae').read_bytes()
ids=[t.read('Q',272+i*16)[0] for i in range(186)]
files=set(map(int,re.findall(r'a000_(\d+)',Path('names481696.txt').read_text())))
labels=defaultdict(list)
for l in Path('clipmap.txt').read_text().splitlines():
 a,_,*v=l.split()
 labels[int(a[5:])].extend(x.removesuffix('_CMSG') for x in v)
ai=defaultdict(list)
b=Path('dump.txt').read_text()
names=re.findall(r'SETTABLE.*?; .(\w+). ',b.split('function <')[0])
assert len(names)==70
for name,fn in zip(names,b.split('function <')[1:]):
 for i in set(map(int,re.findall(r'LOADK.*?; ([345]\d{3})\n',fn))):
  if name not in ('Activate','Kengeki_Activate'):ai[i].append(name)
desc={0:'常态待机／初始化',1:'用途待确认',2:'用途待确认',1040:'常态转战斗',3000:'三连斩起手',3001:'三连斩第二刀',3002:'三连斩收尾',3003:'二连击，可接 3005',3005:'含投技关联判定，疑似抓取起手',3006:'单击，可接在 3005 后',3008:'快速单击',3010:'单击，可接 3005 或 3011',3011:'单击，可接 3005',3012:'单击，与 3011 共用参数 110',3013:'含投技关联判定，疑似抓取',3015:'连段起手，可接 3016 或 3017',3016:'连段单击，可接 3004 或 3006',3017:'3015 后续，与 3010 共用参数 100',3018:'无直接攻击判定，脚本中与 3019 同组',3021:'剑戟交锋后单击，可接 3005',3022:'剑戟交锋后单击，可接 3003',3023:'二连击，与 3003 共用参数 30、31',3025:'左滑步可接的延迟单击',3026:'中断响应单击',3027:'滑步追击／道具惩罚单击',3040:'吐纳',3061:'蹁跹，四段连斩',3062:'交锋反击，可接 3002',3066:'交锋反击，与 3006 共用参数 60',3067:'快速反击，当前变招后接后滑步',3068:'交锋反击，单击',3070:'交锋连段起手，可接 3023',3075:'交锋二连击',3080:'后撤收刀入鞘 → 十字斩',3100:'防反响应，含突进／射击应对',3101:'防反响应，自身效果 5026 分支',3102:'防反响应，连续防御分支',4100:'投技施放方',5000:'常态前走',5201:'后滑步',5202:'左滑步',5203:'右滑步',7000:'开始下落',7010:'下落循环',7020:'落地',7021:'落地死亡起始',7600:'架势崩溃时下落',7610:'架势崩溃下落循环',7620:'架势崩溃落地',8050:'推挤反应·前',8051:'推挤反应·后',8120:'击飞·前',8121:'击飞·后',8130:'强击飞',8300:'架势崩溃·前',8301:'架势崩溃·后',8310:'大幅架势崩溃',8320:'空中架势崩溃',8550:'破防·右',8551:'破防·左',8900:'火焰反应',9200:'火焰受击混合层',9600:'攻击被精准弹反的叠加层',9700:'攻击被防住的叠加层',9999:'多部位混合占位',10000:'死亡起始',10001:'死亡待机',10161:'特殊死亡待机',20110:'暗杀血液反应',20160:'特殊中毒反应',40000:'附加混合层',400000:'战斗待机',400001:'用途待确认',401000:'战斗转常态',401040:'战斗姿态切换',401050:'开始防御',500000:'防御待机',501040:'结束防御'}
for i in [3004,3019,3020,3024,3060]:desc[i]='疑似十字斩变体，与 3080 共用参数 70、71'
for base,prefix in [(5400,'常态'),(405400,'战斗'),(505400,'防御')]:
 for j,v in enumerate(['左转 90°','右转 90°','左转 180°','右转 180°']):desc[base+j]=prefix+v
for j,v in enumerate('前后左右'):
 for base,prefix in [(8000,'轻受击'),(8010,'中受击'),(8020,'重受击'),(9500,'受击叠加'),(405000,'战斗走'),(505000,'防御走')]:desc[base+j]=prefix+'·'+v
 if j!=1:desc[405010+j]='战斗跑·'+v
for j in range(2):
 for base,prefix in [(8400,'永真精准弹反'),(8500,'永真普通格挡'),(8502,'永真特殊格挡')]:desc[base+j]=prefix+['·右至左','·左至右'][j]
 for base,prefix in [(8600,'攻击被弹开 1 型'),(8604,'攻击被弹开 3 型'),(8650,'空体力弹刀反应'),(8704,'攻击未弹开 3 型')]:desc[base+j]=prefix+['·右','·左'][j]
desc[8604]+='，日志中见于蹁跹末刀后'
rows=[]
for n in ids:
 lab=' / '.join(dict.fromkeys(labels[n])) if n!=9999 else 'PartBlend_NoAdd 等'
 if 12000<=n<14000:desc[n]='被投技／处决方'+('·死亡' if 'Death' in lab else '')
 if 20000<=n<=21007:desc.setdefault(n,'事件动作，具体场景待确认')
 if 41000<=n<41500:desc[n]='面部表情混合层'
 if 41500<=n<41600:desc[n]='口型同步层'
 cat=next(v for top,v in [(2999,'姿态'),(3099,'攻击与招式'),(3199,'防反'),(4199,'投技'),(6999,'移动'),(7999,'下落'),(8399,'受击'),(8799,'格挡与弹刀'),(9999,'反应与叠加'),(11999,'死亡'),(13999,'投技'),(29999,'事件'),(49999,'表情与叠加'),(999999,'移动与姿态')] if n<=top)
 e,g,u,h,c,d,f,_=t.anim(n)[1]
 hits=[]
 for j in range(c):
  a,z,p=t.read('3Q',e+j*24)
  if t.read('I',p)[0]==1:
   hits.append((t.read('f',a)[0],t.read('f',z)[0],t.read('i',p+24)[0]))
 key=f'a000_{n:06}'
 x,y=t.read('2i',h+24)
 file=key+'.hkx' if n in files else ('无同名文件，头部引用 '+str(y if x==256 else x) if n!=400001 else '无同名文件')
 basis='用户命名' if n in [3040,3061,3080,5202,5203] else '推测' if '疑似' in desc[n] else '待辨认' if '待确认' in desc[n] else '脚本／判定' if 3000<=n<=3102 or n==5201 else '行为状态'
 rows.append([n,desc[n],cat,basis,' · '.join(f'{a:.3f}–{z:.3f} [{v}]' for a,z,v in sorted(hits)),key, file,lab,', '.join(ai[n])])
head=['编号','动作含义','类别','依据','攻击窗口（秒）[参数]','动作检索名','包内文件或引用','行为状态','原版 AI 引用']
assert len(set(ids))==186 and len(files)==157
with open('永真动作表.csv','w',encoding='utf-8-sig',newline='') as f:
 w=csv.writer(f);w.writerow(head);w.writerows(rows)
print([r[:2] for r in rows if not r[7]])
page="""<!doctype html><html lang="zh-CN"><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>永真 · 动作图鉴</title>
<style>body{background:#f6f3ea;color:#262924;font:15px/1.6 'Microsoft Yahei',sans-serif;margin:3vw}h1{font: bold 32px SimSun,serif;margin:8px 0}small,b{color:#953f2c}p{max-width:960px}input,button,select{padding:9px 13px;font:inherit;border:1px solid #c6bfae;border-radius:6px;background:white}button{cursor:pointer}button:hover{background:#eaded1}nav{display:flex;flex-wrap:wrap;gap:8px;align-items:center;margin:20px 0 12px}div{max-height:68vh;overflow:auto;border:1px solid #ddd4c5}table{border-spacing:0;font-size:14px;width:100%}td,th{padding:9px 13px;text-align:left;white-space:nowrap;border-bottom:1px solid #ded9cf}td:nth-child(2),td:nth-child(5),td:last-child{white-space:normal;min-width:185px}th{position:sticky;top:0;background:#283d38;color:white}tr:nth-child(odd){background:#fffcf6}tr:hover{background:#f2dfcb}td:first-child{font:bold 15px monospace;color:#953f2c}td:nth-child(6){font-family:monospace}</style>
<small>SEKIRO　／　C7400　　永真</small><h1>动作与判定索引</h1>
<p>186 条时间轴，157 个同名 HKX。搜索编号、中文名、行为状态或方括号内的参数。攻击窗口取自当前 chain 版 TAE 类型 1 事件，按动画时间计，加速后实际耗时会缩短。多个窗口可能重叠，不能直接当作命中次数。</p>
<p>“用户命名”沿用你的叫法。“脚本／判定”描述动作功能。相同参数只说明攻击判定有关联，具体刀路仍需看动画。无同名文件时列出时间轴头部引用。检索名沿用你给的 HKT 名称主干，包内实际扩展名为 HKX。</p>
<nav><input id=q placeholder="例如 3061、滑步、[70]"><select id=cat><option value="">所有类别</option>OPTIONS</select><button onclick="go('滑步')">滑步</button><button onclick="go('十字斩')">十字斩</button><button onclick="go('弹')">弹反与弹刀</button><button onclick="go('')">全部</button><b id=count></b></nav>
<div><table><thead><tr>HEAD</tr></thead><tbody>ROWS</tbody></table></div>
<script>const q=document.querySelector('#q'),cat=document.querySelector('#cat'),rows=[...document.querySelectorAll('tbody tr')];function filter(){let n=0;for(const r of rows){r.hidden=!!((cat.value&&r.cells[2].textContent!==cat.value)||!r.textContent.toLowerCase().includes(q.value.trim().toLowerCase()));if(!r.hidden)n++}document.querySelector('#count').textContent=n+' / 186';document.querySelector('div').scrollTop=0}function go(v){cat.value='';q.value=v;filter()}q.oninput=cat.onchange=filter;filter()</script></html>"""
page=page.replace('OPTIONS',''.join('<option>'+v+'</option>' for v in dict.fromkeys(r[2] for r in rows))).replace('HEAD',''.join('<th>'+v+'</th>' for v in head)).replace('ROWS',''.join('<tr>'+''.join('<td>'+html.escape(str(x) or '—')+'</td>' for x in r)+'</tr>' for r in rows))
Path('永真动作图鉴.html').write_text(page,encoding='utf8')
assert page.count('<tr>')==187 and '蹁跹' in page
