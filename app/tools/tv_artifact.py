#!/usr/bin/env python3
"""미얀마어 필수 회화 한 장 보기 — data/newdlg/TV/tv_*.json → HTML (한 화면 한 편, 채팅형)
  python3 app/tools/tv_artifact.py <out.html>"""
import glob, html, json, sys
from pathlib import Path
GIT = Path(__file__).resolve().parents[2]
# tv_01~05 는 전 언어 공통 주제라 원고에 why 가 없다 — 여기서 적는다
WHY = {
 'tv_01': '숫자 0~9와 전화번호 읽기는 첫날부터 쓰는 기초입니다. 미얀마 숫자 글자(၀~၉)도 함께 익힙니다.',
 'tv_02': '시(နာရီ)·분(မိနစ်)과 「다 돼 간다」 같은 시간 표현은 약속을 잡을 때마다 나옵니다.',
 'tv_03': '요일 이름이 길고 서로 비슷해(일요일 တနင်္ဂနွေ · 월요일 တနင်္လာ) 처음에 가장 자주 헷갈립니다.',
 'tv_04': '짯(ကျပ်) 단위로 값을 묻고 깎는 말은 시장·택시에서 바로 필요합니다.',
 'tv_05': '미얀마어는 만(သောင်း)·십만(သိန်း)·백만(သန်း)에 낱말이 따로 있어 한국어 「만·억」 감각과 어긋납니다.',
}
E = html.escape
eps = [json.load(open(f, encoding='utf-8')) for f in sorted(glob.glob(str(GIT / 'data/newdlg/TV/tv_*.json')))]
secs, nav = [], []
for n, d in enumerate(eps, 1):
    sp = d['speakers']; first = next(iter(sp))
    head, _, hook = d['title'].partition(' · ')
    rows = []
    for t in d['turns']:
        me = t['speaker'] == first; tw = t['num'] == d.get('twist')
        note = f'<p class="note">{E(t["note"])}</p>' if t.get('note') else ''
        rows.append(f'<li class="turn{" me" if me else ""}{" tw" if tw else ""}"><span class="who">{E(sp.get(t["speaker"], t["speaker"]))}</span>'
                    f'<div class="bub"><p class="my" lang="my">{E(t["my"])}</p><p class="ko">{E(t["ko"])}</p>{note}</div></li>')
    ex = ''.join(f'<span class="chip" lang="my">{E(x)}</span>' for x in d.get('expressions', []))
    why = d.get('why') or WHY.get(d['id'], '')
    secs.append(f'''<section class="ep" id="{d['id'].replace('_', '-')}" aria-label="{E(d['title'])}">
<header><p class="no">{n} / {len(eps)} · {E(head.replace(' 필수 회화', '').replace(' 필수 다이얼로그', ''))}</p><h2>{E(hook or head)}</h2>
<dl><dt>주제</dt><dd>{E(d.get('goal', ''))}</dd><dt>고른 까닭</dt><dd>{E(why)}</dd><dt>장면</dt><dd>{E(d.get('scene', ''))}</dd></dl>
<div class="chips">{ex}</div></header>
<ol class="chat">{''.join(rows)}</ol></section>''')
    nav.append(f'<a href="#{d["id"].replace("_", "-")}">{n}</a>')
CSS = '''
:root{/* 한 화면 한 편: 가로로 넘기는 채팅 화면. 종이빛 바탕, 청록 강조, 반전 줄만 주황 */
--bg:#f3f5f4;--card:#fff;--ink:#17211f;--mute:#5d6b68;--line:#d9e0de;--acc:#0b6b62;--me:#dcefeb;--tw:#b4541a;
--body:"Noto Sans KR","Apple SD Gothic Neo",sans-serif;--my:"Noto Sans Myanmar","Padauk","Myanmar Text",sans-serif;color-scheme:light}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#111716;--card:#1a2321;--ink:#e8efed;--mute:#9aaaa6;--line:#2c3936;--acc:#5fc9bb;--me:#17393a;--tw:#f0a060;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#111716;--card:#1a2321;--ink:#e8efed;--mute:#9aaaa6;--line:#2c3936;--acc:#5fc9bb;--me:#17393a;--tw:#f0a060;color-scheme:dark}
*{box-sizing:border-box}html,body{height:100%;margin:0}
body{background:var(--bg);color:var(--ink);font-family:var(--body);display:flex;flex-direction:column}
.top{display:flex;align-items:center;gap:12px;padding:10px 16px;border-bottom:1px solid var(--line);flex-wrap:wrap}
.top h1{font-size:17px;margin:0;font-weight:700}.top .sub{color:var(--mute);font-size:13px}
nav{display:flex;gap:4px;margin-left:auto;flex-wrap:wrap}
nav a,button{font:inherit;font-size:13px;min-width:30px;padding:5px 8px;text-align:center;border:1px solid var(--line);border-radius:6px;background:var(--card);color:var(--ink);text-decoration:none;cursor:pointer;font-variant-numeric:tabular-nums}
nav a.on{background:var(--acc);border-color:var(--acc);color:var(--card);font-weight:700}
a:focus-visible,button:focus-visible{outline:2px solid var(--acc);outline-offset:2px}
.deck{flex:1;min-height:0;display:flex;overflow-x:auto;scroll-snap-type:x mandatory}
.ep{flex:0 0 100%;min-width:0;scroll-snap-align:start;overflow-y:auto;padding:20px 16px 40px}
.ep>*{max-width:680px;margin-inline:auto}
.no{color:var(--acc);font-size:13px;font-weight:700;margin:0 0 4px}
h2{font-size:24px;line-height:1.3;margin:0 0 14px;text-wrap:balance}
dl{display:grid;grid-template-columns:max-content 1fr;gap:6px 14px;margin:0;font-size:14px;line-height:1.6}
dt{color:var(--mute)}dd{margin:0}
.chips{display:flex;flex-wrap:wrap;gap:6px;margin-top:12px}
.chip{font-family:var(--my);font-size:14px;line-height:1.9;padding:0 10px;border:1px solid var(--line);border-radius:999px;background:var(--card)}
.chat{list-style:none;padding:0;margin-top:22px;display:flex;flex-direction:column;gap:12px}
.turn{display:flex;flex-direction:column;align-items:flex-start;gap:3px}.turn.me{align-items:flex-end}
.who{font-size:12px;color:var(--mute);font-family:var(--my),var(--body)}
.bub{max-width:86%;background:var(--card);border:1px solid var(--line);border-radius:4px 14px 14px 14px;padding:9px 13px}
.me .bub{background:var(--me);border-color:transparent;border-radius:14px 4px 14px 14px}
.tw .bub{border:2px solid var(--tw)}.tw .who::after{content:" · 반전";color:var(--tw);font-family:var(--body)}
.my{font-family:var(--my);font-size:18px;line-height:1.9;margin:0}
.ko{font-size:14px;line-height:1.55;margin:4px 0 0;color:var(--mute)}
.note{font-size:12.5px;line-height:1.6;margin:6px 0 0;padding-top:6px;border-top:1px dashed var(--line);color:var(--mute);font-family:var(--my),var(--body)}
.foot{display:flex;justify-content:space-between;gap:8px;padding:8px 16px;border-top:1px solid var(--line)}
'''
JS = '''
const deck=document.querySelector('.deck'),eps=[...deck.children],links=[...document.querySelectorAll('nav a')];
const cur=()=>Math.round(deck.scrollLeft/deck.clientWidth);
const go=i=>{i=Math.max(0,Math.min(eps.length-1,i));deck.scrollTo({left:i*deck.clientWidth,behavior:matchMedia('(prefers-reduced-motion:reduce)').matches?'auto':'smooth'})};
const mark=()=>{const i=cur();links.forEach((a,k)=>a.classList.toggle('on',k===i));if(location.hash!=='#'+eps[i].id)history.replaceState(null,'','#'+eps[i].id)};
links.forEach((a,k)=>a.addEventListener('click',e=>{e.preventDefault();go(k)}));
document.getElementById('prev').onclick=()=>go(cur()-1);document.getElementById('next').onclick=()=>go(cur()+1);
addEventListener('keydown',e=>{if(e.key==='ArrowLeft')go(cur()-1);if(e.key==='ArrowRight')go(cur()+1)});
deck.addEventListener('scroll',()=>requestAnimationFrame(mark));
const jump=()=>{const k=eps.findIndex(s=>'#'+s.id===location.hash);if(k>=0)deck.scrollTo({left:k*deck.clientWidth})};
addEventListener('hashchange',jump);jump();mark();
'''
out = f'''<!DOCTYPE html>
<html lang="ko"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>미얀마어 필수 회화</title>
<meta name="claude:search" content="미얀마어 필수 회화 {len(eps)}편을 한 화면에 한 편씩 채팅 모양으로 보여 주는 원고 보기. 편마다 주제와 고른 까닭, 장면, 미얀마어 원문과 한국어 뜻, 반전 줄 표시가 있다. 좌우로 넘겨 가며 읽는다.">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Noto+Sans+KR:wght@400;700&family=Noto+Sans+Myanmar:wght@400;600&display=swap">
<style>{CSS}</style></head><body>
<div class="top"><h1>미얀마어 필수 회화</h1><span class="sub">{len(eps)}편 · 원고 검토용 (12-25 검수 반영)</span><nav aria-label="편 고르기">{''.join(nav)}</nav></div>
<main class="deck">{''.join(secs)}</main>
<div class="foot"><button id="prev" type="button">← 앞 편</button><button id="next" type="button">다음 편 →</button></div>
<script>{JS}</script></body></html>'''
Path(sys.argv[1]).write_text(out, encoding='utf-8')
print(len(eps), '편', len(out), '자')
