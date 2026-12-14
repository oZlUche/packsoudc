#!/usr/bin/env bash
# 跑 A9 计时工具（tools/p04/a9_timing.gd），再查日志：工具结束（「A9 完成」或「A9 不通过」）之前出现的引擎 ERROR 一律算失败
# （Codex be0f3937b：别让绘制错误被退出 0 盖住）。结束之后的退出残留（RID、资源、纹理、着色器）照现有分类不算。
# 用法：GODOT=... PACKSDC_TEXT_SIZE=small|medium|large bash tools/p04/a9_run.sh <out.tsv> [zh|en] [日志路径]
#       bash tools/p04/a9_run.sh --check-log <日志>   只查一份已有日志，不跑工具（拿旧日志验这层检查本身）
# 退出码：工具自己的非零退出码原样返回；工具退出 0 但运行中有 ERROR → 3
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
if [ "${1:-}" = "--check-log" ]; then
  LOG="${2:?日志路径}"
  code=0
else
  OUT="${1:?out.tsv}"
  LANG_="${2:-zh}"
  LOG="${3:-${OUT%.tsv}.log}"
  timeout 900 xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path "$ROOT" --rendering-driver opengl3 --audio-driver Dummy \
    --script res://tools/p04/a9_timing.gd -- "$OUT" "$LANG_" >"$LOG" 2>&1
  code=$?
fi
end=$(grep -n -m1 -E "^A9 (完成|不通过)" "$LOG" | cut -d: -f1)
[ -z "$end" ] && end=$(wc -l <"$LOG")
bad=$(head -n "$end" "$LOG" | grep -c "^ERROR")
if [ "$bad" -gt 0 ]; then
  echo "运行中有 $bad 条 ERROR："
  head -n "$end" "$LOG" | grep -A4 "^ERROR" | head -40
fi
echo "A9_RUN tool_exit=$code run_errors=$bad log=$LOG"
[ "$code" -ne 0 ] && exit "$code"
[ "$bad" -gt 0 ] && exit 3
exit 0
