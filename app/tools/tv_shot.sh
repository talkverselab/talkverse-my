#!/bin/zsh
# 필수 회화 확인 컷 — flutter test -d 로 돌리며 SHOT: 줄마다 simctl 캡처(Flutter 3.50 은 drive 가 print 를 안 넘김, NOTICES 12-13).
U=$1; OUT=$2; mkdir -p $OUT
flutter test integration_test/tv_essential_shot_test.dart -d $U 2>&1 | while IFS= read -r l; do
  print -r -- "$l" | grep -E "ESSENTIAL:|SHOT:|EXCEPTION|Error|passed|failed"
  [[ $l == *SHOT:* ]] && xcrun simctl io $U screenshot --type=png "$OUT/${l##*SHOT:}.png" >/dev/null 2>&1
done
