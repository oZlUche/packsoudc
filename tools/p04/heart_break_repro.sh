#!/usr/bin/env bash
# 跑 heart_break_repro.gd，按场景数 heart_break 三角化报错。用法：GODOT=... bash tools/p04/heart_break_repro.sh [场景,逗号分隔] [日志路径]
# 输出每个场景一行：场景、END 行、报错条数。没有 END 行（脚本没跑完）退出 2
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
SCN="${1:-watch,skipreplay,click,leave,step}"
LOG="${2:-${TMPDIR:-/tmp}/heart_break_repro.log}"
timeout 900 xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path "$ROOT" --rendering-driver opengl3 --script res://tools/p04/heart_break_repro.gd -- "$SCN" >"$LOG" 2>&1
code=$?
awk '
/^HBR .* BEGIN/ { cur=$2; n[cur]=0; next }
/triangulation failed/ { if (cur!="") n[cur]++; next }
/^HBR .* END/ { end[$2]=$0; next }
END { for (k in end) printf "%s\t%d\t%s\n", k, n[k], end[k] }
' "$LOG" | sort
grep -q "^HBR DONE" "$LOG" || { echo "没跑完（退出 $code），见 $LOG"; exit 2; }
exit 0
