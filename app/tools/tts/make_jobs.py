#!/usr/bin/env python3
"""감정 계획 → PC 작업 파일(D:\\tts_test\\job 에 넣는다). 미얀마어는 참고 음성·문장 **모두 VoxCPM2**(vox_jobs.json 하나만, moss_jobs.json 은 만들지 않는다 — MOSS 는 미얀마어 미지원).
  python3 tools/tts/make_jobs.py <출력폴더> --refs [편id...]   쓰이는 (목소리, 감정) 참고 음성 → vox_jobs.json (out/ref_my/<목소리>_<감정>.wav; 편을 주면 그 편들만)
  python3 tools/tts/make_jobs.py <출력폴더> <편id>...          문장 조각 → vox_jobs.json (out/my/<편>/<턴>_<조각>_<c|m|f>.wav)
PC 폴더는 언어별로 분리(ref_my/·my/) — 목소리 이름·편 id 가 다른 언어와 같아서 한 폴더를 쓰면 생성기가 "이미 있음"으로 건너뛴다.
vox_batch.py 의 작업 칸: out · text · instruct(괄호로 글 앞에 붙음) · reference(job 폴더 기준 경로) · seed. language 칸은 없다(모델이 표기로 언어를 판단)."""
import json, sys
import ttslib as L
SENT_INSTRUCT = True     # 문장 조각에도 "<목소리 설명>, <감정 지시>" 를 붙인다(참고 음성 + 지시 — 첫 시험에서 지시가 소리로 읽히면 False 로)


def instruct(v, e):
    return f"{L.V['voices'][v]['desc']}, {L.V['emotions'][e]['instruct']}"


def main():
    out, eps = sys.argv[1], sys.argv[2:]
    if eps and eps[0] == '--refs':
        ids = eps[1:] or L.planned()
        need = sorted({(v, e) for ep in ids for _, v, e, _ in L.seg_files(ep)})
        vox = [{'out': f'ref_my/{v}_base.wav', 'text': L.V['base_text'], 'instruct': L.V['voices'][v]['desc']} for v in sorted({v for v, _ in need})]
        for v, e in need:
            vox.append({'out': f'ref_my/{v}_{e}.wav', 'text': L.V['emotions'][e]['ref'], 'instruct': instruct(v, e), 'reference': f'out/ref_my/{v}_base.wav'})
        json.dump(vox, open(f'{out}/vox_jobs.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0); print(len(vox), 'vox(refs)'); return
    vox = []
    for ep in eps:
        for f, v, e, text in L.seg_files(ep):
            j = {'out': f'my/{ep}/{f}', 'text': text, 'reference': f'out/ref_my/{v}_{e}.wav'}
            if SENT_INSTRUCT:
                j['instruct'] = instruct(v, e)
            vox.append(j)
    json.dump(vox, open(f'{out}/vox_jobs.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0); print(len(vox), 'vox(sentences)')


if __name__ == '__main__':
    main()
