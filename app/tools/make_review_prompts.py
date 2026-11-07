#!/usr/bin/env python3
"""회화 교차 검수 프롬프트 생성 — 공통 원칙 §13 ②(Grok + Gemini, "지적만, 수정 금지", 항목별 개수 출력).

  python3 tools/make_review_prompts.py          # docs/review/<날짜>_prompt.md + <날짜>_result_grok.md·_result_gemini.md(빈 틀)
세션에 Grok·Gemini API 키가 없으므로(2026-11-02 확인) 프롬프트 파일을 만들어 두고 사용자가 두 모델에 붙여 넣은 뒤
결과를 _result_*.md 에 붙인다 → 지적 반영 → 원어민 검수 전까지 status "draft".
"""
import json
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "assets/data/dialogues"  # 편 파일 R*/<주제>/*.json (2026-11-07 새 구조)
OUT = ROOT / "docs/review"

HEADER = """당신은 미얀마어(표준 양곤 구어) 원어민 수준 검수자입니다.
아래 미얀마어 회화 학습 문장 {n}개를 **검수만** 하세요.

⚠️ 절대 규칙
- **문장을 고치거나 다시 쓰지 마세요. 수정안·대안 제시 금지.** 틀린 곳을 '지적'만 합니다.
- 각 문장의 문제 유무만 판정합니다.

검수 항목(각 문장):
1. 철자·문법(조사·종결사·부정 မ~ဘူး·의문 လား/လဲ) 정확성
2. 실제 미얀마 사람이 일상 대화에서 쓰는 자연스러운 표현인가(교과서체·번역체면 지적)
3. 한국어 뜻(ko)과 의미 일치
4. 한글 독음(rd)이 실제 발음과 맞는가(유기음·무기음, 비음 종성, 유성음화)
5. 말투 일관성 — 낯선 사이·거래는 정중(ပါ), 화자 성별에 맞는 1인칭(남 ကျွန်တော် / 여 ကျွန်မ)
6. 회화용 길이 적절성(한 턴이 너무 길면 지적)

출력 형식(문장별 한 줄): #번호 | OK 또는 문제 | (문제일 때만) 항목번호 + 한 줄 사유
마지막 줄에 항목별 지적 개수와 검수한 문장 수(N/{n})를 적으세요.

"""


def main():
    episodes = [json.loads(f.read_text(encoding="utf-8")) for f in sorted(SRC.glob("R*/*/*.json"))]
    lines, k = [], 0
    for ep in episodes:
        lines.append(f"\n## {ep['id']} {ep.get('title', '')} ({ep.get('scene', '')})")
        for t in ep.get("turns", []):
            k += 1
            lines.append(f"#{k} [{t['speaker']}] {t.get('my') or t.get('es', '')} | rd: {t.get('rd', '')} | ko: {t.get('ko', '')}")
    OUT.mkdir(parents=True, exist_ok=True)
    stamp = date.today().isoformat()
    (OUT / f"{stamp}_prompt.md").write_text(HEADER.format(n=k) + "\n".join(lines) + "\n", encoding="utf-8")
    for model in ("grok", "gemini"):
        p = OUT / f"{stamp}_result_{model}.md"
        if not p.exists():
            p.write_text(f"# {model} 검수 결과 — {stamp}\n\n(사용자가 {stamp}_prompt.md 를 붙여 넣고 받은 출력을 여기에 붙인다 — 아직 없음)\n", encoding="utf-8")
    print(f"{k}문장 → {OUT.relative_to(ROOT)}/{stamp}_prompt.md")


if __name__ == "__main__":
    main()
