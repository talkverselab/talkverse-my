#!/bin/bash
# 장면 컷 요청 묶음(2026-11-22 심사용 10장) — uk 순서 「my 시작」을 받은 뒤에만. 크롬 규칙(메모리 chrome-rule): 켜기 전 부하·스왑 확인, 끝나면 크롬·터널 끔.
#   bash tools/grok/scenes_run.sh r1_survival_s1:1,2,3,4 r1_love_a1:1,2,3,4 r1_culture_a1:1,4
# 컷 1 을 먼저 그리고, 나머지 컷은 그 1번 컷을 장소 기준으로 첨부. 이미 있는 jpg 는 건너뜀. 한도(종료 코드 3)면 멈춤.
cd "$(dirname "$0")/../.." || exit 1
S=../data/review/scenes; SHEET=../data/review/art/chars_my_v1.jpg
read -r load swap < <(ssh macmini4 'uptime | sed -E "s/.*averages?: ([0-9.]+).*/\1/"; sysctl -n vm.swapusage | sed -E "s/.*used = ([0-9.]+)M.*/\1/"' | tr '\n' ' ')
echo "M4 부하 $load 스왑 ${swap}M"
if awk -v l="$load" -v s="$swap" 'BEGIN{exit !(l>=20 || s>=4096)}'; then echo "부하·스왑 높음 — 켜지 않음"; exit 4; fi
ssh macmini4 'nohup "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --remote-debugging-port=9245 --user-data-dir=$HOME/chrome-grok-my --no-first-run --no-default-browser-check about:blank >/dev/null 2>&1 & sleep 6; /usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 9245'
ssh -fN -o ExitOnForwardFailure=yes -L 9245:127.0.0.1:9245 macmini4
cleanup() { ssh macmini4 'pkill -f "user-data-dir=$HOME/chrome-grok-my"'; pkill -f "9245:127.0.0.1:9245 macmini4"; echo "크롬·터널 끔"; }
trap cleanup EXIT
python3 tools/grok/scene_prompts_my.py "$@" >/dev/null
rc=0
for arg in "$@"; do
  ep=${arg%%:*}; cuts=$(echo "${arg#*:}" | tr ',' '\n' | sort -n)
  for n in $cuts; do
    out=$S/${ep}_$n.jpg; [ -s "$out" ] && { echo "SKIP $ep $n"; continue; }
    att=("$SHEET"); [ "$n" != 1 ] && [ -s "$S/${ep}_1.jpg" ] && att+=("$S/${ep}_1.jpg")
    GROK_CDP_PORT=9245 /usr/bin/python3 tools/grok/grok_req.py "$S/${ep}_${n}_prompt.md" "$out" "${att[@]}" --model 빠른 --wait 300
    r=$?; echo "== $ep 컷 $n 종료 $r"
    [ $r = 3 ] && { echo "LIMIT — 멈춤"; exit 3; }
    [ $r != 0 ] && rc=1
    sleep 20
  done
done
exit $rc
