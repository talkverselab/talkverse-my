#!/usr/bin/env python3
"""새 회화 리뷰 페이지(사용자 12-02 「리뷰페이지 아티팩트로 만들어줘」) — <git>/data/review/newdlg/<id>.json 을 모아 한 페이지로.
  python3 tools/review_newdlg_my.py <나갈 파일.html>
리뷰(편마다 「좋아요」·메모)는 아티팩트 db 문서 reviews/newdlg_v1 {ok:{id:true}, notes:{id:글}} 에 저장 — 다시 올려도 남는다."""
import json, os, sys, datetime
APP = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); ND = os.path.dirname(APP) + '/data/review/newdlg'
P = json.load(open(f'{ND}/plan.json', encoding='utf-8')); eps = []
for lv in ('L1', 'L2'):
    for e in P[lv]:
        f = f'{ND}/{e["id"]}.json'
        d = json.load(open(f, encoding='utf-8')) if os.path.exists(f) else None
        ff = f'{ND}/{e["id"]}_f.json'; fd = json.load(open(ff, encoding='utf-8')) if os.path.exists(ff) else None
        eps.append(dict(id=e['id'], lv=lv, sit=e['situation'], who=e['who'], t=d['title'] if d else '', ok=bool(d and d['pass']), why=d['why'] if d else '', cov=d['cov'] if d else None,
                        out=d['out'] if d else [], zw=len(d['zone_words']) if d else 0, turns=[[t['speaker'], t['my'], t['rd'], t['ko']] for t in d['turns']] if d else [],
                        ft=[[t['speaker'], t['my'], t['rd'], t['ko']] for t in fd['turns']] if fd else []))
now = datetime.datetime.now().strftime('%m-%d %H:%M')
page = r'''<meta name="claude:viewport-fit-sides" content="cover">
<title>미얀마어 새 회화 리뷰</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+KR:wght@400;500;700&family=Noto+Sans+Myanmar:wght@400;600&display=swap">
<style>
/* 배치: 위에 진행 숫자와 거르기, 아래로 편 카드(채팅 말풍선) — 카드마다 「좋아요」와 메모 */
:root{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;--a:#b58a00;--asoft:#f4ecd0;--b:#e9eeec;--ok:#1f8a6b;--no:#c2552d;
--kr:"Noto Sans KR",system-ui,sans-serif;--my:"Noto Sans Myanmar","Noto Sans KR",sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--a:#d9b23a;--asoft:#3a3216;--b:#262f2c;--ok:#4fc3a0;--no:#f09a6a;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--a:#d9b23a;--asoft:#3a3216;--b:#262f2c;--ok:#4fc3a0;--no:#f09a6a;color-scheme:dark}
body{background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.6;padding-block:24px 60px;padding-left:max(16px,env(safe-area-inset-left,0px));padding-right:max(16px,env(safe-area-inset-right,0px))}
main{max-width:720px;margin:0 auto;display:flex;flex-direction:column;gap:18px}
h1{font-size:24px;margin:0}p{margin:0}.mut{color:var(--mut);font-size:13px}
.bar{display:flex;flex-wrap:wrap;gap:6px}.bar button{font:inherit;font-size:13px;border:1px solid var(--line);background:var(--card);color:var(--fg);border-radius:999px;padding:5px 12px;cursor:pointer}
.bar button[aria-pressed="true"]{background:var(--fg);color:var(--bg);border-color:var(--fg);font-weight:700}button:focus-visible,textarea:focus-visible{outline:2px solid var(--a);outline-offset:2px}
.ep{background:var(--card);border:1px solid var(--line);border-radius:12px;padding:14px;display:flex;flex-direction:column;gap:10px}
.hd{display:flex;flex-wrap:wrap;gap:6px 10px;align-items:baseline}.hd b{font-size:16px}.tag{font-size:11px;border-radius:5px;padding:1px 7px;background:var(--b);white-space:nowrap}
.tag.ok{background:var(--ok);color:var(--bg)}.tag.no{background:var(--no);color:var(--bg)}
.tn{display:flex;flex-direction:column;gap:8px}.t{max-width:86%;border-radius:12px;padding:8px 12px;background:var(--b);align-self:flex-start;min-width:0}.t.A{align-self:flex-end;background:var(--asoft)}
.t .m{font-family:var(--my);font-size:18px;line-height:1.85;overflow-wrap:anywhere}.t .r{font-size:12px;color:var(--mut)}.t .k{font-size:13.5px}.t i{font-style:normal;font-size:10px;color:var(--mut)}
.why{font-size:12.5px;color:var(--no)}.out{font-family:var(--my);font-size:13px;color:var(--mut)}
.rv{display:flex;gap:8px;align-items:flex-start}.rv button{font:inherit;font-size:13px;border:1px solid var(--line);background:var(--card);color:var(--fg);border-radius:8px;padding:6px 12px;cursor:pointer;white-space:nowrap}
.rv button[aria-pressed="true"]{background:var(--ok);border-color:var(--ok);color:var(--bg);font-weight:700}
textarea{font:inherit;font-size:13.5px;flex:1;min-width:0;min-height:38px;border:1px solid var(--line);border-radius:8px;padding:7px 9px;background:var(--bg);color:var(--fg);resize:vertical}
#st{font-size:12px;color:var(--mut)}
</style>
<main>
<header><h1>미얀마어 새 회화 리뷰</h1>
<p class="mut">__NOW__ 기준 · Gemini가 남자판(알렉스)을 쓰고 Claude가 검수해 여자판(스텔라)으로 바꿨습니다. L1은 짧은 채팅 8턴, L2는 연애 위주 12턴. 오른쪽 말풍선이 학습자입니다. L2 여자판은 상대가 아직 메 그대로입니다(정해지면 바꿉니다).</p>
<p class="mut" id="sum" style="margin-top:6px"></p><p id="st" style="margin-top:4px">저장소에 연결하는 중…</p></header>
<div class="bar" id="bar"></div>
<div id="list" style="display:flex;flex-direction:column;gap:14px"></div>
</main>
<script>
const E=__DATA__;let R={ok:{},notes:{}},ref=null,cur='got',G='m',saving=Promise.resolve();
const esc=s=>String(s).replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
const F=[['got','받은 편'],['L1','L1'],['L2','L2'],['pass','형식 통과'],['fail','형식에 걸림'],['todo','리뷰 안 한 편'],['all','전체']];
const show=e=>cur==='all'||(cur==='got'&&e.turns.length)||(cur===e.lv&&e.turns.length)||(cur==='pass'&&e.ok)||(cur==='fail'&&e.turns.length&&!e.ok)||(cur==='todo'&&e.turns.length&&!R.ok[e.id]&&!R.notes[e.id]);
function draw(){
 const got=E.filter(e=>e.turns.length);
 document.getElementById('sum').textContent=`받은 편 ${got.length}/${E.length} · 형식 통과 ${E.filter(e=>e.ok).length} · 좋아요 ${got.filter(e=>R.ok[e.id]).length} · 메모 ${got.filter(e=>R.notes[e.id]).length}`;
 document.getElementById('bar').innerHTML=`<button id="g-m" data-g="m" aria-pressed="${G==='m'}">남자판 · 알렉스</button><button id="g-f" data-g="f" aria-pressed="${G==='f'}">여자판 · 스텔라</button><span style="width:100%"></span>`+F.map(f=>`<button id="f-${f[0]}" data-f="${f[0]}" aria-pressed="${cur===f[0]}">${f[1]}</button>`).join('');
 document.getElementById('list').innerHTML=E.filter(show).map(e=>`<section class="ep"><div class="hd"><span class="tag">${e.lv} · ${e.id}</span><b>${esc(e.t||'(아직 못 받음)')}</b>${e.turns.length?`<span class="tag ${e.ok?'ok':'no'}">${e.ok?'형식 통과':'형식에 걸림'}</span><span class="tag">레벨 낱말 ${e.cov}% · 밖 ${e.out.length}종 · 구간 낱말 ${e.zw}</span>`:''}</div>
<p class="mut">${esc(e.sit)} · 상대 ${esc(e.who)}</p>${e.why?`<p class="why">${esc(e.why)}</p>`:(e.out.length?`<p class="out">레벨 밖: ${esc(e.out.join(' · '))}</p>`:'')}
<div class="tn">${(G==='f'&&e.ft.length?e.ft:e.turns).map((t,i)=>`<div class="t ${t[0]}"><i>${i+1} · ${t[0]==='A'?(G==='f'?'스텔라':'알렉스'):'상대'}${G==='f'&&e.turns[i]&&e.turns[i][1]!==t[1]?' · 여자판에서 바뀐 줄':''}</i><div class="m">${esc(t[1])}</div><div class="r">${esc(t[2])}</div><div class="k">${esc(t[3])}</div></div>`).join('')}</div>
${e.turns.length?`<div class="rv"><button id="ok-${e.id}" data-ok="${e.id}" aria-pressed="${!!R.ok[e.id]}">좋아요</button><textarea id="n-${e.id}" data-n="${e.id}" placeholder="고칠 점·메모">${esc(R.notes[e.id]||'')}</textarea></div>`:''}</section>`).join('')||'<p class="mut">해당하는 편이 없습니다.</p>';
}
const st=t=>document.getElementById('st').textContent=t;
function save(){ if(!ref){st('저장소에 연결되지 않아 이 기기에만 보입니다.');return} st('저장하는 중…'); saving=saving.then(()=>ref.set({ok:R.ok,notes:R.notes,at:new Date().toISOString()})).then(()=>st('저장했습니다.'),()=>st('저장하지 못했습니다. 다시 눌러 주세요.')); }
document.getElementById('bar').addEventListener('click',e=>{const b=e.target.closest('button');if(!b)return;if(b.dataset.g)G=b.dataset.g;else cur=b.dataset.f;draw()});
document.getElementById('list').addEventListener('click',e=>{const b=e.target.closest('button[data-ok]');if(!b)return;const id=b.dataset.ok;if(R.ok[id])delete R.ok[id];else R.ok[id]=true;b.setAttribute('aria-pressed',!!R.ok[id]);save();document.getElementById('sum').textContent=document.getElementById('sum').textContent.replace(/좋아요 \d+/,'좋아요 '+Object.keys(R.ok).length)});
document.getElementById('list').addEventListener('change',e=>{const a=e.target.closest('textarea[data-n]');if(!a)return;const v=a.value.trim();if(v)R.notes[a.dataset.n]=v;else delete R.notes[a.dataset.n];save()});
draw();
(async()=>{const tm=setTimeout(()=>st('저장소에 연결하지 못했습니다. 메모는 저장되지 않습니다.'),10000);
 try{const db=await (window.claude&&window.claude.use?window.claude.use('db'):null);clearTimeout(tm);if(!db){st('저장소를 쓸 수 없는 보기입니다. 메모는 저장되지 않습니다.');return}
  ref=db.doc('reviews/newdlg_v1');const s=await ref.get();const d=s&&(typeof s.data==='function'?s.data():(s.data!==undefined?s.data:s));
  if(d&&typeof d==='object'){R.ok=d.ok||{};R.notes=d.notes||{}}st('저장소에 연결했습니다. 좋아요와 메모는 바로 저장됩니다.');draw()}
 catch(_){clearTimeout(tm);st('저장소를 읽지 못했습니다. 메모는 저장되지 않습니다.')}})();
</script>'''
open(sys.argv[1], 'w', encoding='utf-8').write(page.replace('__NOW__', now).replace('__DATA__', json.dumps(eps, ensure_ascii=False, separators=(',', ':')).replace('<', '\\u003c')))
print('편', len(eps), '받음', sum(bool(e['turns']) for e in eps), '통과', sum(e['ok'] for e in eps))
