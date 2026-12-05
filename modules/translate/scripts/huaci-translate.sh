#!/usr/bin/env bash
# 划词翻译：监听 Wayland primary selection
# 关键：打字时 primary selection 会逐字变化，必须过滤掉"同一段文字在增长/缩短"
# 只在"跳到另一段文字"且稳定后才翻译
# 翻译源：MyMemory（免费、无需 key、国内可达）
# 调试：HUACI_DRY=1 只写日志
set -uo pipefail

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"
# 自动找当前 Wayland display（niri 一般叫 wayland-1/2）
if [ -z "${WAYLAND_DISPLAY:-}" ] || [ ! -S "$XDG_RUNTIME_DIR/$WAYLAND_DISPLAY" ]; then
  newest=$(ls -t "$XDG_RUNTIME_DIR"/wayland-* 2>/dev/null | head -1)
  [ -n "$newest" ] && export WAYLAND_DISPLAY=$(basename "$newest")
fi

LOG="${XDG_STATE_HOME:-$HOME/.local/state}/huaci/huaci.log"
mkdir -p "$(dirname "$LOG")"
POLL=0.3
MINLEN=4
MAXLEN=400

seen=""
log() { printf '%s %s\n' "$(date +%H:%M:%S)" "$*" >>"$LOG"; }
urlenc() { node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>process.stdout.write(encodeURIComponent(s)))'; }
jget()   { node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{try{const t=JSON.parse(s).responseData.translatedText;if(t&&t!=="null")process.stdout.write(t)}catch(e){}})'; }

while true; do
  text=$(wl-paste --primary --no-newline 2>/dev/null) || text=""
  if [ -n "$text" ] && [ "$text" != "$seen" ]; then
    # 1) 增长 / 缩短（还在同一段里编辑）→ 跳过
    if [[ "$text" == "$seen"* ]] || [[ "$seen" == "$text"* ]]; then
      seen="$text"; sleep $POLL; continue
    fi
    # 2) 等稳定
    sleep 0.5
    text2=$(wl-paste --primary --no-newline 2>/dev/null) || text2=""
    if [ "$text2" != "$text" ]; then seen="$text2"; sleep $POLL; continue; fi
    seen="$text"

    n=${#text}
    if [ "$n" -lt "$MINLEN" ] || [ "$n" -gt "$MAXLEN" ]; then sleep $POLL; continue; fi

    if printf '%s' "$text" | grep -qP '^[\p{Han}\p{P}\s]+$'; then
      pair="zh-CN|en"; label="中→英"
    else
      pair="en|zh-CN"; label="英→中"
    fi

    enc=$(printf '%s' "$text" | urlenc)
    resp=$(curl -s --max-time 8 "https://api.mymemory.translated.net/get?q=${enc}&langpair=${pair}" 2>/dev/null)
    out=$(printf '%s' "$resp" | jget)
    if [ -z "$out" ]; then log "fail: ${text:0:24}"; sleep $POLL; continue; fi
    log "ok [$label] ${text:0:30} -> ${out:0:30}"

    if [ "${HUACI_DRY:-0}" = "1" ]; then
      printf '%s\n' "$out"
    else
      printf '%s\n%s\n' "$out" "$text" \
        | fuzzel --dmenu --prompt="译文(Enter=复制) " --lines=8 --width=72 2>/dev/null \
        | wl-copy 2>/dev/null
    fi
  fi
  sleep $POLL
done
