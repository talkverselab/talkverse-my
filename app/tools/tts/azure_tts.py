#!/usr/bin/env python3
"""미얀마어 회화 조각 음성 — Microsoft Azure 음성(사용자 결정 2026-11-08: VoxCPM2 대신 Azure, 안 되면 Google).
감정 계획(`data/tts/plan/<편>.json`)의 조각을 VoxCPM2 와 같은 이름(`<작업폴더>/wav/<편>/<턴>_<조각>_<c|m|f>.wav`)으로 만든다 → 그 뒤
`qa.py`(받아쓰기는 미얀마어에서 쓸 수 없으니 길이·음량만)·`pack.py` 는 그대로.

  AZURE_SPEECH_KEY=… AZURE_SPEECH_REGION=… python3 tools/tts/azure_tts.py <작업폴더> <편id>...   # 편을 안 주면 계획 있는 전편
  python3 tools/tts/azure_tts.py <작업폴더> --list-voices                                          # my-MM 목소리 확인
키는 환경 변수로만 받는다(파일·로그에 남기지 않음 — 보통 `doppler run -p keys -c prd -- python3 …`).

my-MM 신경망 목소리는 두 개(여 Nilar · 남 Thiha)뿐이라 인물은 **음높이·속도(prosody)** 로 구분하고, 감정은 같은 방법으로 약하게 싣는다
(미얀마어는 감정 스타일 미지원). 값은 아래 CAST·EMO 한 곳에서 고친다."""
import json
import os
import sys
import time
import urllib.request
from pathlib import Path
from xml.sax.saxutils import escape

import ttslib as L

FEMALE, MALE = "my-MM-NilarNeural", "my-MM-ThihaNeural"
# 목소리 이름(voices.json) → (Azure 목소리, 음높이, 속도)
CAST = {
    "af": (FEMALE, "+0%", "+0%"), "am": (MALE, "+0%", "+0%"),
    "susu": (FEMALE, "+6%", "+0%"), "may": (FEMALE, "+0%", "+8%"), "woman_y": (FEMALE, "+4%", "+4%"),
    "woman_m": (FEMALE, "-4%", "-4%"), "woman_o": (FEMALE, "-10%", "-12%"),
    "koko": (MALE, "-4%", "-10%"), "zaw": (MALE, "-8%", "-2%"), "man_y": (MALE, "+4%", "+4%"),
    "man_m": (MALE, "-2%", "+0%"), "man_o": (MALE, "-10%", "-12%"), "monk": (MALE, "-12%", "-15%"),
}
# 감정 → (음높이 더하기, 속도 더하기) — 약하게(공통 품질 기준 §5 "subtle")
EMO = {
    "neutral": (0, 0), "polite": (0, -4), "stiff": (-2, -6), "cheerful": (4, 4), "amused": (3, 2), "teasing": (3, 4),
    "excited": (6, 8), "surprised": (8, 4), "shout": (6, 6), "tsukkomi": (5, 6), "annoyed": (-2, 4), "sad": (-5, -10),
    "worried": (-2, -6), "flustered": (3, 8), "shy": (2, -6), "gentle": (-1, -8),
}
OUT_FMT = "riff-24khz-16bit-mono-pcm"


def pct(base: str, add: int) -> str:
    v = int(base.rstrip("%")) + add
    return f"{v:+d}%"


def ssml(text: str, voice_key: str, emotion: str) -> str:
    voice, pitch, rate = CAST.get(voice_key, CAST["man_m"])
    dp, dr = EMO.get(emotion, (0, 0))
    return ("<speak version='1.0' xml:lang='my-MM'>"
            f"<voice name='{voice}'><prosody pitch='{pct(pitch, dp)}' rate='{pct(rate, dr)}'>{escape(text)}</prosody></voice></speak>")


def synth(body: str, key: str, region: str) -> bytes:
    req = urllib.request.Request(
        f"https://{region}.tts.speech.microsoft.com/cognitiveservices/v1", data=body.encode("utf-8"), method="POST",
        headers={"Ocp-Apim-Subscription-Key": key, "Content-Type": "application/ssml+xml",
                 "X-Microsoft-OutputFormat": OUT_FMT, "User-Agent": "talkverse-my-tts"})
    for i in range(4):
        try:
            with urllib.request.urlopen(req, timeout=30) as r:
                return r.read()
        except Exception as e:  # 429·일시 오류 → 기다렸다 다시
            if i == 3:
                raise
            time.sleep(2 * (i + 1))


def list_voices(key: str, region: str):
    req = urllib.request.Request(f"https://{region}.tts.speech.microsoft.com/cognitiveservices/voices/list",
                                 headers={"Ocp-Apim-Subscription-Key": key})
    with urllib.request.urlopen(req, timeout=30) as r:
        for v in json.load(r):
            if v.get("Locale") == "my-MM":
                print(v["ShortName"], v.get("Gender"), v.get("StyleList", []))


def main():
    key, region = os.environ.get("AZURE_SPEECH_KEY"), os.environ.get("AZURE_SPEECH_REGION", "koreacentral")
    if not key:
        sys.exit("AZURE_SPEECH_KEY 가 없습니다 — doppler run 등으로 환경 변수를 넣어 실행")
    work, args = Path(sys.argv[1]).expanduser(), sys.argv[2:]
    if args[:1] == ["--list-voices"]:
        return list_voices(key, region)
    eps = args or L.planned()
    made = skipped = 0
    for ep in eps:
        d = work / "wav" / ep
        d.mkdir(parents=True, exist_ok=True)
        for f, voice, emotion, text in L.seg_files(ep):
            out = d / f
            if out.exists() and out.stat().st_size > 1000:
                skipped += 1
                continue
            out.write_bytes(synth(ssml(text, voice, emotion), key, region))
            made += 1
        print(f"{ep}: 완료", flush=True)
    print(f"만듦 {made} · 건너뜀 {skipped}")


if __name__ == "__main__":
    main()
