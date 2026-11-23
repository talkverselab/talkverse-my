#!/bin/bash
# Grok 회화 다시 쓰기 묶음(크롬 규칙: 켜기 전 부하·스왑 확인, 끝나면 크롬·터널 끔) — uk 「재개」 순서를 받은 뒤에만.
#   GROK_ROUND=3 bash tools/grok/rewrite_run.sh r3_life_b5 r3_love_b3 ...
cd "$(dirname "$0")/../.." || exit 1
read -r load swap < <(ssh macmini4 'uptime | sed -E "s/.*averages?: ([0-9.]+).*/\1/"; sysctl -n vm.swapusage | sed -E "s/.*used = ([0-9.]+)M.*/\1/"' | tr '\n' ' ')
echo "M4 부하 $load 스왑 ${swap}M"
if awk -v l="$load" -v s="$swap" 'BEGIN{exit !(l>=20 || s>=4096)}'; then echo "부하·스왑 높음 — 켜지 않음"; exit 4; fi
ssh macmini4 'nohup "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" --remote-debugging-port=9245 --user-data-dir=$HOME/chrome-grok-my --no-first-run --no-default-browser-check about:blank >/dev/null 2>&1 & sleep 6; /usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 9245'
ssh -fN -o ExitOnForwardFailure=yes -L 9245:127.0.0.1:9245 macmini4
cleanup() { ssh macmini4 'pkill -f "user-data-dir=$HOME/chrome-grok-my"'; pkill -f "ssh -fN -o ExitOnForwardFailure=yes -L 9245:127.0.0.1:9245 macmini4"; echo "크롬·터널 끔"; }
trap cleanup EXIT
for id in "$@"; do python3 tools/grok/rewrite_request.py $(ls assets/data/dialogues/R*/*/$id.json) >/dev/null; done
GROK_STOP_ON_LIMIT=1 GROK_CDP_PORT=9245 /usr/bin/python3 tools/grok/grok_run.py "$@" --wait 180
