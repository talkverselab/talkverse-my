#!/usr/bin/env python3
"""편 JSON 들 → 사용자 리뷰용 단일 HTML(폰 열람) — 일본어앱 tools/review_html.py 를 미얀마어용으로.
  python3 tools/review_html.py [<출력.html>] [<편.json>...]    기본 = <git 루트>/data/review/REVIEW_my.html, 편 파일 전부(assets/data/dialogues/R*/*/*.json)
턴마다 세 줄(미얀마어 / 한글 독음 / 한국어) + note, 반전 턴 표시, 상태 배지(통과·리뷰 대기), 장면 그림(서버 매니페스트에 있을 때만, 584 폭 표시·누르면 1168 원본, lazy).
회화 음성: data/tts/audio_my.json 에 있는 편은 턴마다 재생 버튼(남자/여자, 소리가 같으면 하나) + 전체 듣기. 아직 없으면 버튼 없이 글만.
만든 뒤 uk 세션에 「REVIEW_my 갱신」 한 줄 → https://talkverse.uk/talkverse/review/my/ 에 재배포."""
import json, sys, html, datetime, glob, urllib.request
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent)); import worklog as WL  # noqa: E402
APP = Path(__file__).resolve().parent.parent
args = sys.argv[1:]
out = Path(args[0]) if args else APP.parent / 'data/review/REVIEW_my.html'
files = args[1:] or sorted(glob.glob(str(APP / 'assets/data/dialogues/R*/*/*.json')))
eps = [json.load(open(p, encoding='utf-8')) for p in files]
try:
    _m = json.load(urllib.request.urlopen(urllib.request.Request(f'https://auth.talkverse.uk/art/my/scene/manifest?t={datetime.datetime.now():%s}', headers={'User-Agent': 'talkverse-my/0.1'}), timeout=30))
    CUT = {(i['episode'], int(i['cut'])): (_m['base'] + i['key_584'], _m['base'] + i['key_1168']) for i in _m['items']}
except Exception as e:
    print('장면 그림 매니페스트 없음:', e); CUT = {}
_af = APP / 'data/tts/audio_my.json'
AUD = json.load(open(_af, encoding='utf-8')) if _af.exists() else {}
EMO = {'stiff': '긴장·딱딱', 'flustered': '당황', 'excited': '흥분', 'amused': '유쾌', 'teasing': '놀림', 'shout': '버럭', 'cheerful': '밝음', 'tsukkomi': '받아치기', 'gentle': '다정',
       'neutral': '담담', 'polite': '공손', 'sad': '슬픔', 'annoyed': '짜증', 'surprised': '놀람', 'shy': '수줍음', 'worried': '걱정'}
TW = {'chaos': '사고 커짐', 'slip': '말실수', 'reveal': '의외 사실', 'emotion': '심쿵', 'ignore': '읽씹'}


def aurl(r):
    return f"https://auth.talkverse.uk/art/{r['key']}?v={r['sha1'][:8]}"


def play(eid, n):
    """턴의 재생 버튼. 모든 턴에 남성판·여성판 두 줄 — 소리가 같으면(sha1) 버튼 하나만."""
    rs = {r['voice']: r for r in AUD.get(eid, []) if r['turn'] == n}
    if not rs:
        return ''
    m, f = rs.get('m'), rs.get('f')
    emo = ' → '.join(EMO.get(x, x) for x in (m or f)['emotion'].split('+'))
    if m and f and m['sha1'] != f['sha1']:
        bs = f"<button class='pl vm' data-u='{aurl(m)}' onclick='p1(this)'>▶ 남자</button><button class='pl vf' data-u='{aurl(f)}' onclick='p1(this)'>▶ 여자</button>"
    else:
        bs = f"<button class='pl vc' data-u='{aurl(m or f)}' onclick='p1(this)'>▶ 재생</button>"
    return f"<div class=au>{bs}<span class=em>감정: {emo}</span></div>"


def audio_head(e):
    if e['id'] not in AUD:
        return ''
    k = f"{e['id']}:audio"
    return (f"<div class=aubox><b>🔊 음성 품질 확인</b> — 문장마다 감정을 넣은 생성 음성입니다. 학습자 이름은 남성판 「အဲလက်စ် 알렉스」, 여성판 「အမ်မာ 엠마」입니다(화면의 대본은 이름 자리 그대로)."
            f"<div class=au><button class=pl onclick=\"pa(this,'m')\">▶ 전체 듣기(남자 학습자)</button><button class=pl onclick=\"pa(this,'f')\">▶ 전체 듣기(여자 학습자)</button></div>"
            f"<div class=rv><textarea data-k='{k}' placeholder='음성 리뷰 — 목소리·감정·억양·속도…'></textarea><button onclick=\"sv(this)\">저장</button></div><div class=rs data-s='{k}'></div></div>")


def fig(eid, n, label):
    key = f'{eid}:cut{n}'; u = CUT.get((eid, n))
    pic = f"<a href='{u[1]}' target=_blank><img loading=lazy src='{u[0]}' width=584 height=392 alt='컷 {n} {label}'></a>" if u else "<div class=nopic>그림 없음</div>"
    return (f"<figure>{pic}<figcaption>컷 {n} · {label}</figcaption><div class=rv><textarea data-k='{key}' placeholder='이 그림 리뷰…'></textarea><button onclick=\"sv(this)\">저장</button></div><div class=rs data-s='{key}'></div></figure>")


def cuts(e, n):
    if not CUT:
        return ''
    f = [fig(e['id'], n, '남자 학습자')]
    if (e['id'] + '_f', n) in CUT:
        f.append(fig(e['id'] + '_f', n, '여자 학습자'))
    return f"<div class=cuts>{''.join(f)}</div>"


css = """body{font-family:-apple-system,'Noto Sans KR','Noto Sans Myanmar','Padauk',sans-serif;max-width:860px;margin:0 auto;padding:16px;background:#fff;color:#0a2540;line-height:1.5}
h1{font-size:20px}h2{font-size:17px;margin:28px 0 4px;color:#a8861c}.meta{font-size:12px;color:#6b7c93;margin-bottom:12px}
.t{margin:10px 0;padding:10px 12px;border-radius:12px;background:#f6f8fb;border:1px solid #e6ebf1}.t.A{background:#fbf7ea}.t.tw{border-color:#a8861c}
.sp{font-size:11px;color:#6b7c93}.my{font-size:19px;font-weight:600;line-height:1.7}.rd{font-size:13px;color:#635bff}.ko{font-size:14px}.nt{font-size:11.5px;color:#6b7c93;margin-top:2px}
.ok{display:inline-block;font-size:11px;padding:1px 6px;border-radius:8px;background:#e6f4ea;color:#1b7f3b}.dr{display:inline-block;font-size:11px;padding:1px 6px;border-radius:8px;background:#fff1e0;color:#b77548}
.twb{display:inline-block;font-size:11px;padding:1px 6px;border-radius:8px;background:#f3ebcf;color:#7a5f0c;margin-left:4px}
.nav a{display:inline-block;margin:2px 6px 2px 0;font-size:12px;color:#635bff}
.rv{display:flex;gap:6px;margin-top:8px}.rv textarea{flex:1;min-width:0;min-height:38px;border:1px solid #cfd8e3;border-radius:8px;padding:6px 8px;font:inherit;font-size:14px;background:#fff;color:#0a2540;resize:vertical}
.rv button{border:0;border-radius:8px;padding:0 12px;background:#635bff;color:#fff;font-size:13px;cursor:pointer}.rv button.ok{background:#1b7f3b}.rv button.err{background:#b42318}
.rs{font-size:11px;color:#6b7c93;margin-top:2px}.ep{margin:0 0 6px}.ep textarea{min-height:46px}
.cuts{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin:16px 0 8px}.cuts figure{margin:0;min-width:0}.cuts figure:only-child{grid-column:1/-1;max-width:584px}
.cuts img{display:block;width:100%;height:auto;border-radius:10px;background:#eef1f5}.cuts figcaption{font-size:11.5px;color:#6b7c93;margin-top:3px}.nopic{aspect-ratio:3/2;display:flex;align-items:center;justify-content:center;border-radius:10px;background:#fff1e0;color:#b77548;font-size:13px}
.au{display:flex;flex-wrap:wrap;align-items:center;gap:6px;margin-top:6px}.pl{border:1px solid #cfd8e3;border-radius:16px;padding:5px 12px;background:#fff;color:#0a2540;font-size:13px;cursor:pointer}.pl.on{background:#635bff;border-color:#635bff;color:#fff}
.em{font-size:12px;color:#a8861c}.aubox{margin:10px 0;padding:10px 12px;border:1px solid #a8861c;border-radius:12px;font-size:14px}.t.now{outline:2px solid #635bff}
@media(max-width:560px){.cuts{grid-template-columns:1fr}}"""
parts = [f"<!doctype html><html lang=ko><head><meta charset=utf-8><meta name=viewport content='width=device-width,initial-scale=1'><title>미얀마어 회화 리뷰</title><style>{css}</style></head><body>",
         f"<h1>미얀마어 회화 리뷰 시트</h1><div class=meta>갱신 {datetime.datetime.now():%Y-%m-%d %H:%M} · {len(eps)}편 · 턴마다 미얀마어 / 한글 독음 / 한국어 · 금색 테두리 = 반전 턴 · 고칠 곳은 편 id·턴 번호로</div>"
         + (f"<div class=aubox>🔊 음성이 들어간 편 {len(AUD)}편 — 편마다 「전체 듣기」와 턴별 재생 버튼이 있습니다.</div>" if AUD else '<div class=meta>🔇 음성은 아직 없습니다(생성 뒤 갱신).</div>') + "<div class=nav>"]
parts += [f"<a href='#{e['id']}'>{html.escape(e['title'])}</a>" for e in eps] + ['</div>']
for e in eps:
    tag = f"<span class=ok>통과 {html.escape(str(e['approved']))}</span>" if e.get('approved') else f"<span class=dr>{'리뷰 대기' if e.get('status', 'draft') == 'draft' else html.escape(str(e.get('status')))}</span>"
    tag += f"<span class=twb>반전 {e.get('twist')}턴 · {TW.get(e.get('twist_type'), e.get('twist_type') or '')}</span>"
    sp = ' · '.join(f'{k}={v}' for k, v in e['speakers'].items())
    parts.append(f"<h2 id='{e['id']}'>{html.escape(e.get('emoji', ''))} {html.escape(e['title'])} <small>{e['id']}</small></h2>"
                 f"<div class='rv ep'><textarea data-k='{e['id']}:all' placeholder='이 편 전체 리뷰 — 통과 / 다시 / 턴이 너무 짧다 등…'></textarea><button onclick=\"sv(this)\">저장</button></div><div class=rs data-s='{e['id']}:all'></div>"
                 f"<div class=meta>{tag}<br>{html.escape(e.get('scene', ''))}<br>{e.get('region')} · {e.get('island')} · {e.get('kind')} · {e.get('register')} · 턴 {len(e['turns'])} · {html.escape(sp)}</div>" + audio_head(e))
    for t in e['turns']:
        key = f"{e['id']}:{t['num']}"; tw = t['num'] == e.get('twist') or 'twist' in (t.get('tags') or [])
        if t['num'] % 2:
            parts.append(cuts(e, (t['num'] + 1) // 2))
        at = (' · ' + t['at']) if t.get('at') else ''
        stamp = (' ' + t['stamp']) if t.get('stamp') else ''
        unread = ' · 읽지 않음' if t.get('read') is False else ''
        parts.append(f"<div class='t {t['speaker']}{' tw' if tw else ''}'><div class=sp>{t['num']} {t['speaker']}{at}{unread}{' · ★ 반전' if tw else ''}</div><div class=my lang=my>{html.escape(t['my'])}{stamp}</div><div class=rd>{html.escape(t.get('rd', ''))}</div><div class=ko>{html.escape(t['ko'])}</div>"
                     f"{('<div class=nt>' + html.escape(t['note']) + '</div>') if t.get('note') else ''}{play(e['id'], t['num'])}"
                     f"<div class=rv><textarea data-k='{key}' placeholder='이 턴 리뷰…'></textarea><button onclick=\"sv(this)\">저장</button></div><div class=rs data-s='{key}'></div></div>")
    if e.get('review', {}).get('final'):
        parts.append(f"<div class=meta>최종: {html.escape(WL.get(e['id']).get('final', ''))}</div>")
parts.append("""<script>
const API='https://talkverse.uk/api/review/my';  // uk 세션이 여는 저장 API(POST {key,text,at} / GET → {key:{text,at}})
const LS='review_my_v1';
function ld(){try{return JSON.parse(localStorage.getItem(LS)||'{}')}catch(e){return {}}}
function st(k,m,c){const el=document.querySelector(`[data-s="${k}"]`);if(el){el.textContent=m;}const b=document.querySelector(`[data-k="${k}"]`).nextElementSibling;b.className=c||'';}
function fill(d){for(const k in d){const t=document.querySelector(`[data-k="${k}"]`);if(t&&!t.value){t.value=d[k].text||'';const s=document.querySelector(`[data-s="${k}"]`);if(s)s.textContent='저장됨 '+(d[k].at||'');}}}
async function sv(btn){const ta=btn.previousElementSibling,k=ta.dataset.k,text=ta.value.trim(),at=new Date().toLocaleString('ko-KR',{hour12:false});
 const d=ld();d[k]={text,at};try{localStorage.setItem(LS,JSON.stringify(d))}catch(e){}
 st(k,'저장 중…','');
 try{const r=await fetch(API,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify({key:k,text,at})});
  if(!r.ok)throw new Error(r.status);st(k,'서버 저장됨 '+at,'ok');}
 catch(e){st(k,'폰에만 저장됨 '+at+' (서버 연결 안 됨)','err');}}
const AU=new Audio();AU.preload='auto';let Q=[],B=null;
function off(){if(B)B.classList.remove('on');document.querySelectorAll('.t.now').forEach(x=>x.classList.remove('now'));}
function stop(){Q=[];AU.pause();off();B=null;}
function go(b,u){off();B=b;b.classList.add('on');AU.src=u;AU.play().catch(()=>stop());}
function p1(b){if(B===b&&!AU.paused){stop();return;}stop();go(b,b.dataset.u);}
function pa(b,g){if(B===b){stop();return;}stop();const box=b.closest('.aubox');let e=box;const L=[];while((e=e.nextElementSibling)&&e.tagName!=='H2'){if(!e.classList.contains('t'))continue;const x=e.querySelector('.pl.v'+g)||e.querySelector('.pl.vc');if(x)L.push(x);}
 Q=L.slice();B=b;b.classList.add('on');nx();}
function nx(){const x=Q.shift();if(!x){stop();return;}const t=x.closest('.t');document.querySelectorAll('.t.now').forEach(y=>y.classList.remove('now'));t.classList.add('now');t.scrollIntoView({block:'center',behavior:'smooth'});AU.src=x.dataset.u;AU.play().catch(()=>stop());}
AU.onended=()=>{if(Q.length){setTimeout(nx,350);}else{stop();}};
(async()=>{fill(ld());try{const r=await fetch(API);if(r.ok){fill(await r.json());}}catch(e){}})();
</script></body></html>""")
out.parent.mkdir(parents=True, exist_ok=True)
out.write_text('\n'.join(parts), encoding='utf-8'); print(out, len(eps), '편', '음성', len(AUD), '편')
