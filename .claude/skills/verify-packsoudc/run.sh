#!/usr/bin/env bash
# verify-packsoudc 的启动器：体检 → 一次性存档目录 → 有图形地跑一个走查脚本 → 收尾（保留截图）。
#
#   bash .claude/skills/verify-packsoudc/run.sh doctor
#   bash .claude/skills/verify-packsoudc/run.sh <专项名或走查脚本路径> <截图目录> [-- 传给脚本的参数，如 --profile=slice]
#   专项名：setup map battle loot camp（walks/ 下同名脚本）
#
# 退出码：走查脚本自己的退出码（0 = 走通）；3 = 体检没过；124 = 超时（默认 600 秒，VERIFY_TIMEOUT 可改）。
set -u
ROOT="$(git -C "$(dirname "${BASH_SOURCE[0]}")" rev-parse --show-toplevel)"
. "$ROOT/tools/_godot.sh"

doctor() {
  if [ ! -x "$GODOT" ]; then echo "体检失败：找不到 Godot（$GODOT），用 GODOT=... 指定" >&2; return 3; fi
  local ver; ver="$("$GODOT" --version 2>/dev/null | head -1)"
  case "$ver" in 4.7.*) ;; *) echo "体检失败：Godot 版本是 $ver，要 4.7.x" >&2; return 3;; esac
  if pgrep -f -- '--path .*--script' >/dev/null 2>&1; then
    echo "体检失败：已有一个 Godot 脚本在跑（测试或走查），同一台机器不要同时跑两个" >&2; return 3
  fi
  local log="${TMPDIR:-/tmp}/verify_import.log"
  "$GODOT" --headless --path "$ROOT" --import >"$log" 2>&1
  if grep -q 'SCRIPT ERROR\|Parse Error' "$log"; then
    echo "体检失败：导入时有脚本错误，见 $log" >&2; grep -m5 'SCRIPT ERROR\|Parse Error' "$log" >&2; return 3
  fi
  echo "体检通过：$ver，导入无脚本错误"
}

if [ "${1:-}" = "doctor" ]; then doctor; exit $?; fi
if [ $# -lt 2 ]; then sed -n '4,7p' "${BASH_SOURCE[0]}" >&2; exit 2; fi
SCRIPT="${1#res://}"; SHOTS="$2"; shift 2
# 只给专项名（setup / map / battle / loot / camp）就跑 walks/ 里对应的脚本
case "$SCRIPT" in */*|*.gd) ;; *) SCRIPT=".claude/skills/verify-packsoudc/walks/$SCRIPT.gd";; esac
[ "${1:-}" = "--" ] && shift
doctor || exit 3
mkdir -p "$SHOTS"
SHOTS="$(cd "$SHOTS" && pwd)"
DATA="$(mktemp -d "${TMPDIR:-/tmp}/verify-data.XXXXXX")"
trap 'rm -rf "$DATA"' EXIT          # 只删自己建的临时存档，截图留着

PRE=()
if command -v timeout >/dev/null 2>&1; then PRE+=(timeout "${VERIFY_TIMEOUT:-600}"); fi
if command -v xvfb-run >/dev/null 2>&1 && [ -z "${DISPLAY:-}" ]; then PRE+=(xvfb-run -a -s "-screen 0 1920x1080x24"); fi
LOG="$SHOTS/run.log"
cd "$ROOT"
XDG_DATA_HOME="$DATA" APPDATA="$DATA" VERIFY_SHOTS="$SHOTS" "${PRE[@]}" \
  "$GODOT" --rendering-driver opengl3 --path . --script "res://$SCRIPT" -- "$@" >"$LOG" 2>&1
code=$?
grep -E '^VERIFY_|SCRIPT ERROR|^(USER )?ERROR:' "$LOG" \
  | grep -vE 'leaked|still in use at exit|RID allocations|PagedAllocator|RenderingServer::get_singleton|were never freed|status < 0'   # 退出时的引擎噪声
echo "退出码 $code，日志和截图在 $SHOTS"
exit $code
