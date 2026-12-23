#!/usr/bin/env bash
# 用真实日志造反例，逐个跑 a9_run.sh --check-log，打出「情况、退出码、外壳摘要」表（TSV）。
# 用法：bash tools/p04/a9_check_cases.sh <成功日志> <失败日志（如 PACKSDC_A9_WAIT_MS=1）> [含绘制错误的旧日志 ...]
# 成功日志、失败日志最好是新外壳现场跑出来的（末行有 A9_RUN_EXIT=）；旧日志（没有这一行）也能用。
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OK="${1:?成功日志}"
FAIL="${2:?失败日志}"
shift 2
T="$(mktemp -d)"
trap 'rm -rf "$T"' EXIT

strip_exit() { grep -v -E "^A9_RUN_(EXIT|NOEOL)=" "$1"; }   # 去掉外壳记的进程码，当旧日志用
n=$(grep -n -m1 "^A9 完成：" "$OK" | cut -d: -f1)
[ -z "$n" ] && { echo "成功日志里没有「A9 完成：」" >&2; exit 2; }
before() { head -n $((n - 1)) "$OK" | grep -v -E "^A9_RUN_(EXIT|NOEOL)="; }

cp "$OK" "$T/success"
cp "$FAIL" "$T/failure"
strip_exit "$OK" >"$T/success_no_exit_line"
strip_exit "$FAIL" >"$T/failure_no_exit_line"
head -n 7 "$OK" >"$T/first_7_lines"
{ before; printf "A9 完成："; } >"$T/cut_at_colon"
{ before; printf "A9 完成：\n"; } >"$T/colon_then_newline"
{ before; printf "A9 完成：   \n"; } >"$T/blank_path"
{ before; printf "A9 完成：/tmp/x/zh_sm"; } >"$T/cut_mid_path"
{ before; printf "A9 完成：/tmp/x.tsv\nA9_RUN_NOEOL=1\nA9_RUN_EXIT=0\n"; } >"$T/live_half_line_marked"
: >"$T/empty_file"
mkdir "$T/path_is_directory"
{ cat "$T/success_no_exit_line"; echo "A9_RUN_EXIT=124"; } >"$T/recorded_exit_124"
{ cat "$T/success_no_exit_line"; echo "A9_RUN_EXIT=0"; echo "A9_RUN_EXIT=1"; } >"$T/two_exit_codes"
cat "$T/success_no_exit_line" "$T/failure_no_exit_line" >"$T/joined_old_success_then_failure"
cat "$T/failure_no_exit_line" "$T/success_no_exit_line" >"$T/joined_old_failure_then_success"
cat "$OK" "$FAIL" >"$T/joined_live_success_then_failure"
cat "$T/success_no_exit_line" "$T/success_no_exit_line" >"$T/joined_success_twice"

printf "case\texit\tsummary\n"
check() {
  out=$(bash "$ROOT/tools/p04/a9_run.sh" --check-log "$2" 2>&1)
  code=$?
  printf "%s\t%s\t%s\n" "$1" "$code" "$(printf "%s\n" "$out" | tail -n1 | sed 's/^A9_RUN mode=offline //; s/ log=.*//')"
}
for c in success failure success_no_exit_line failure_no_exit_line first_7_lines cut_at_colon colon_then_newline \
  blank_path cut_mid_path live_half_line_marked empty_file path_is_directory recorded_exit_124 two_exit_codes \
  joined_old_success_then_failure joined_old_failure_then_success joined_live_success_then_failure joined_success_twice; do
  check "$c" "$T/$c"
done
check missing_file "$T/does_not_exist"
for f in "$@"; do
  check "draw_errors:$(basename "$f")" "$f"
done
