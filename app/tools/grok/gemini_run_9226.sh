#!/bin/bash
# Gemini 검수 묶음 — M4 9226(~/chrome-grok-vi, 구글 로그인됨) 공용 크롬, uk 순서표(11-22: kk → hi → fa → my → pl → hu)에서 my 차례일 때만.
#   bash tools/grok/gemini_run_9226.sh [목록=../data/review/gemini_list_r3b.tsv]
# 다른 세션의 Gemini 탭이 돌고 있으면 건너뜀(종료 5). 크롬은 켜지도 끄지도 않음(uk 관리). 로그인은 사용자가 M4 에서 직접(11-23) — 쿠키 복사 절대 안 함.
# 한도·모델 안내(BADMODEL)·로봇 확인(BLOCKED)이면 gemini_batch 가 멈춤 → 물러남.
cd "$(dirname "$0")/../.." || exit 1
LIST=${1:-../data/review/gemini_list_r3b.tsv}
P=9226
read -r load swap < <(ssh macmini4 'uptime | sed -E "s/.*averages?: ([0-9.]+).*/\1/"; sysctl -n vm.swapusage | sed -E "s/.*used = ([0-9.]+)M.*/\1/"' | tr '\n' ' ')
echo "M4 부하 $load 스왑 ${swap}M"
if awk -v l="$load" -v s="$swap" 'BEGIN{exit !(l>=20 || s>=4096)}'; then echo "부하·스왑 높음 — 켜지 않음"; exit 4; fi
# 9226 은 uk 가 켜 두고 관리(11-23: 로그인을 지키려고 끄고 켜기는 uk 가 정함) — 꺼져 있으면 켜지 않고 물러남, 끝나도 끄지 않음(탭은 도구가 닫음).
if ! ssh macmini4 "curl -s -m 3 127.0.0.1:$P/json/version" | grep -q Browser; then
  echo "9226 꺼져 있음 — 켜지 않고 물러남(uk 에 알림)"; exit 7
elif ssh macmini4 "curl -s -m 3 127.0.0.1:$P/json/list" | grep -qE '"url": "https://gemini.google.com/app/[0-9a-f]'; then
  # 대화 중인 탭(/app/<채팅id>)만 남의 작업으로 봄 — 처음부터 열려 있는 /app 빈 탭(로그인 확인용)은 무시(hi 73c5140 과 같은 문제)
  echo "9226 에 다른 세션 Gemini 대화 탭이 있음 — 건너뜀"; exit 5
fi
# 이미 M6 에 9226 터널이 있으면(다른 세션 것) 그대로 쓰고 끄지 않음, 없으면 내가 열고 끝나면 내 것만 끔
mytun=0
if ! curl -s -m 3 127.0.0.1:$P/json/version | grep -q Browser; then
  ssh -fN -o ExitOnForwardFailure=yes -L $P:127.0.0.1:$P macmini4 || exit 1
  mytun=1
fi
cleanup() { [ $mytun = 1 ] && pkill -f "ssh -fN -o ExitOnForwardFailure=yes -L $P:127.0.0.1:$P macmini4" && echo "내 터널 끔"; echo "끝(9226 크롬은 그대로)"; }
trap cleanup EXIT
# 로그인 판정(계정 단추 있고 「로그인」 단추 0개) — 로그아웃이면 재시도 없이 물러남(uk 11-23: 쿠키 복사 안 됨, 사용자가 M4 에서 직접 로그인)
login=$(GEMINI_CDP_PORT=$P /usr/bin/python3 tools/grok/gemini_login.py); echo "$(date +%H:%M) $login"
[ "$login" = LOGGEDIN ] || { echo "Gemini 로그아웃 — 물러남(uk 「9226 로그인 확인」 기다림)"; exit 6; }
# 모드 고르기(11-23 새 화면: 「심층 분석」) — 한도면 보내지 않고 물러남
pick=$(GEMINI_CDP_PORT=$P /usr/bin/python3 tools/grok/gemini_pick.py); echo "$(date +%H:%M) $pick"
case "$pick" in PICKED*) ;; *) echo "모드 못 고름 — 물러남"; exit 3;; esac
GEMINI_CDP_PORT=$P /usr/bin/python3 tools/grok/gemini_batch.py "$LIST" -j 1 --gap 60
