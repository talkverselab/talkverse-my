# 미얀마어유니버스 (Talkverse MY)

한국어 화자 대상 미얀마어 학습 앱 — Flutter (Material 3) + Drift, 번들 JSON 콘텐츠(자체 제작).
2026-11-02 아랍어앱(es형 템플릿)을 복사해 만든 단일 앱(`com.talkverse.my`).

## 구조
- `app/` Flutter 앱 — 규칙은 `app/CLAUDE.md`
- `app/tools/content_my.py` 콘텐츠 생성기(회화·표현 포인트·단어·빈도 → `app/assets/data/`)
- `docs/` 이관·설계 메모

## 실행
```bash
cd app
flutter pub get
flutter run -d <device>
```
