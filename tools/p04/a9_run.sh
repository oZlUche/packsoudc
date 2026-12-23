#!/usr/bin/env bash
# 跑 A9 计时工具（tools/p04/a9_timing.gd），再查日志。
# 用法：GODOT=... PACKSDC_TEXT_SIZE=small|medium|large bash tools/p04/a9_run.sh <out.tsv> [zh|en] [日志路径]
#       bash tools/p04/a9_run.sh --check-log <日志>   只查一份已有日志，不跑工具
#
# 判定（现场和离线同一套，Codex be0f3937b / ea5c5619e）：
#   - 日志读不到（不存在、不可读、空）→ 4
#   - 工具自己的结论：「A9 完成：<路径>」= 成功；「A9 不通过」→ 1；「A9 证据写不出去」→ 2；
#     「A9 出发失败」「A9 第一局到不了结算屏」→ 1；一条都没有（截断、崩溃、超时被杀）→ 5；
#     成功行不完整（冒号后没有路径，或是最后一行却没有换行，像是截在半行）→ 5
#   - 结论行不止一条，或「A9_RUN_EXIT=」记了不止一种码（几份日志拼在一起、结论冲突）→ 6
#     （成功行里的路径只要非空，不要求那个文件在当前机器上还在）
#   - 结论之前日志里有任何「ERROR」行 → 3（结论之后的退出残留：RID、资源、纹理、着色器，照现有分类不算）
#   - 现场：工具进程的退出码原样优先返回（非零就返回它，含 timeout 的 124），并写进日志末行「A9_RUN_EXIT=<码>」；
#     离线：从这一行读退出码，没有这一行就记 unknown（不当成 0），这时只按日志内容判
#   - 现场退出 0 但日志内容判失败（或反过来）→ 取非零的那个
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
GODOT="${GODOT:-godot}"
mode=live
if [ "${1:-}" = "--check-log" ]; then
  mode=offline
  LOG="${2:?日志路径}"
  code=unknown
else
  OUT="${1:?out.tsv}"
  LANG_="${2:-zh}"
  LOG="${3:-${OUT%.tsv}.log}"
  timeout 900 xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path "$ROOT" --rendering-driver opengl3 --audio-driver Dummy \
    --script res://tools/p04/a9_timing.gd -- "$OUT" "$LANG_" >"$LOG" 2>&1
  code=$?
  # 工具最后一行没有换行（被截在半行）：先补一行 A9_RUN_NOEOL=1 标出来，免得下面这行把半行「补完整」
  if [ -s "$LOG" ] && [ "$(tail -c1 "$LOG" | wc -l)" -eq 0 ]; then
    printf '\nA9_RUN_NOEOL=1\n' >>"$LOG"
  fi
  echo "A9_RUN_EXIT=$code" >>"$LOG"
fi

report() {  # $1 = 判定退出码，$2 = 说明
  echo "A9_RUN mode=$mode tool_exit=$code verdict=$2 run_errors=${bad:-?} log=$LOG"
  exit "$1"
}

if [ ! -f "$LOG" ] || [ ! -r "$LOG" ] || [ ! -s "$LOG" ]; then
  bad="?"
  report 4 "日志读不到"
fi

codes=$(grep -E "^A9_RUN_EXIT=[0-9]+$" "$LOG" | cut -d= -f2 | sort -u)
ncodes=$(printf "%s" "$codes" | grep -c .)
if [ "$mode" = offline ] && [ "$ncodes" -eq 1 ]; then
  code=$codes
fi

VERDICT_RE="^A9 (完成：|不通过|证据写不出去|出发失败|第一局到不了结算屏)"
nverdict=$(grep -c -E "$VERDICT_RE" "$LOG")
end=$(grep -n -m1 -E "$VERDICT_RE" "$LOG" | cut -d: -f1)
total=$(wc -l <"$LOG")   # 换行数：最后一行没换行时，它不算在里面
if [ "$nverdict" -gt 1 ] || [ "$ncodes" -gt 1 ]; then
  verdict_code=6; verdict="结论冲突（结论行 $nverdict 条，进程码 $(echo ${codes:-无})）"
  [ -z "$end" ] && end=$total   # ERROR 只数到第一条结论行
elif [ -z "$end" ]; then
  verdict_code=5; verdict="没有结论行（截断、崩溃或超时）"
  end=$total
else
  line=$(sed -n "${end}p" "$LOG")
  case "$line" in
    "A9 完成："*)
      path=${line#A9 完成：}
      if [ -z "${path//[[:space:]]/}" ]; then
        verdict_code=5; verdict="成功行不完整（冒号后没有路径）"
      elif [ "$end" -gt "$total" ] || [ "$(sed -n "$((end + 1))p" "$LOG")" = "A9_RUN_NOEOL=1" ]; then
        verdict_code=5; verdict="成功行不完整（截在半行，没有换行）"
      else
        verdict_code=0; verdict="完成"
      fi ;;
    "A9 证据写不出去"*) verdict_code=2; verdict="证据写不出去" ;;
    *) verdict_code=1; verdict="工具判不通过" ;;
  esac
fi
bad=$(head -n "$end" "$LOG" | grep -c "^ERROR")
if [ "$bad" -gt 0 ]; then
  echo "结论之前有 $bad 条 ERROR："
  head -n "$end" "$LOG" | grep -A4 "^ERROR" | head -40
fi

# 进程退出码优先（现场的，或离线从日志读到的）；未知时只按内容
if [ "$code" != unknown ] && [ "$code" -ne 0 ]; then
  report "$code" "进程退出 $code；内容：$verdict"
fi
[ "$verdict_code" -ne 0 ] && report "$verdict_code" "$verdict"
[ "$bad" -gt 0 ] && report 3 "运行中有 ERROR"
report 0 "完成"
