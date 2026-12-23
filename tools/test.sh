#!/usr/bin/env bash
# 跑无头测试。新增带 class_name 的脚本后必须先 --import 重建全局类缓存，
# 否则测试会以 'Identifier "X" not declared' 失败。这里每次都做，省得记。
#
#   GODOT=/path/to/godot_console.exe ./tools/test.sh
#
# 102：带一个词就只跑那些套件（路径或用例标题里含它）：
#
#   bash tools/test.sh safe
#
# 全量跑（不带词）的末尾还查一遍 GDScript 静态警告（tools/warnings.sh，约半分钟），不是 0 就判失败。
# 这台机器上收不了警告时先用 SKIP_WARNINGS=1 跳过，并把原因报给「代码审阅精简」。
set -u
usage() {
  echo "用法: bash tools/test.sh [--smoke | --focus 词 | --related 词... | --full | --deep | 词]" >&2
  exit 2
}
patterns=()
export PACKSDC_DEEP=0
case "${1:-}" in
  --smoke) [ "$#" = 1 ] || usage
    patterns=(test_runner_health.gd test_theme.gd test_run_hooks.gd test_save_migration.gd) ;;
  --focus) [ "$#" = 2 ] || usage; patterns=("$2") ;;
  --related) [ "$#" -ge 2 ] || usage; shift; patterns=("$@") ;;
  --deep) [ "$#" = 1 ] || usage; export PACKSDC_DEEP=1 ;;
  --full|"") [ "$#" -le 1 ] || usage ;;
  --*) usage ;;
  *) [ "$#" = 1 ] || usage; patterns=("$1") ;;
esac
for pattern in "${patterns[@]}"; do
  [[ "$pattern" =~ [^[:space:]] ]] || usage
done

. "$(dirname "${BASH_SOURCE[0]}")/_godot.sh"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
LOG="${TMPDIR:-/tmp}/godot_tests.log"

if [ ! -x "$GODOT" ]; then
  echo "找不到 Godot：$GODOT   （用 GODOT=... 指定）" >&2
  exit 127
fi

# --import 会把整个项目的脚本解析一遍。它的输出以前直接丢掉了，
# 于是 ui/ 里的解析错误只能靠「跑起来才发现」。现在留下来一起检查。
IMPORTLOG="${TMPDIR:-/tmp}/godot_import.log"
"$GODOT" --headless --path "$ROOT" --import >"$IMPORTLOG" 2>&1
import_code=$?
if [ "$import_code" -ne 0 ] || grep -qE 'SCRIPT ERROR|Failed to load script|Parse Error' "$IMPORTLOG"; then
  echo "!! 导入失败 $IMPORTLOG"
  tail -15 "$IMPORTLOG"
  exit 1
fi
export PACKSDC_TEST_STATS="${TMPDIR:-/tmp}/godot_suite_stats.json"
# timeout 不是到处都有（macOS 默认没有）：有就包上，没有就直接跑
# 全量在云端容器已接近 1800 秒（12-16 实测被截断在 test_run_records_261），上限放到 3600 秒
TIMEOUT=""
if command -v timeout >/dev/null 2>&1; then
  TIMEOUT="timeout 3600"
fi
$TIMEOUT "$GODOT" --headless --path "$ROOT" --script res://tests/run_tests.gd -- "${patterns[@]}" >"$LOG" 2>&1
code=$?

# 过滤引擎与插件的噪声，只留测试输出和脚本错误
grep -vE '^\[|Ziva|PluginUpdater|Unreferenced static string|RID allocations|PagedAllocator|Thread object is being destroyed|wait_to_finish' "$LOG" \
  | grep -vE '^\s*$' | tail -60
# 脚本运行时错误会中断所在的套件函数，剩下的断言静默消失，而退出码仍是 0 ——
# 那样覆盖率会悄悄缩水。凡日志里出现 SCRIPT ERROR 一律判失败。
if ! grep -qE '^(通过 |失败 )' "$LOG"; then
  echo "!! 缺少测试结束摘要"
  code=1
fi
echo "套件统计 $PACKSDC_TEST_STATS"
echo "SCRIPT ERROR 数量 $(grep -c 'SCRIPT ERROR' "$LOG")"
if grep -q 'SCRIPT ERROR' "$LOG"; then
  echo ""
  echo "!! 日志中存在 SCRIPT ERROR，断言可能被静默跳过，判为失败"
  grep -n 'SCRIPT ERROR' "$LOG" | head -10
  code=1
fi

# 测试报告 Q01（2026-11-10）：引擎的 ERROR 不让断言失败、也不是 SCRIPT ERROR，以前静默放过。
# 负向用例故意造的错列在 tools/expected_errors.txt；除此以外日志里每一行 "ERROR:" 都判失败
ALLOWED="${TMPDIR:-/tmp}/godot_expected_errors.txt"
grep -vE '^[[:space:]]*(#|$)' "$ROOT/tools/expected_errors.txt" >"$ALLOWED"
UNEXPECTED="$(grep -E '^(USER )?ERROR:' "$LOG" | grep -vEf "$ALLOWED")"
echo "非预期 ERROR 数量 $(printf '%s\n' "$UNEXPECTED" | grep -c .)"
if [ -n "$UNEXPECTED" ]; then
  echo ""
  echo "!! 日志中有意料之外的 ERROR（负向用例故意造的错要登记在 tools/expected_errors.txt），判为失败"
  printf '%s\n' "$UNEXPECTED" | head -10     # 先过滤再截：白名单锚在行首，加了行号就对不上
  code=1
fi

# 只跑了一部分套件时，后面那两步全项目检查照常跑（它们和过滤无关、也快）
# 单元测试只加载 run_tests 够得着的脚本；ui/ 与 tools/ 下的东西改接口时最容易漏。
# 这一步把全项目的 .gd 都 load 一遍，一次 Godot 启动搞定。
CHECKLOG="${TMPDIR:-/tmp}/godot_check_scripts.log"
"$GODOT" --headless --path "$ROOT" --script res://tools/check_scripts.gd \
  >"$CHECKLOG" 2>&1
if [ "$?" -ne 0 ] || ! grep -q '已加载 [0-9]' "$CHECKLOG" || grep -qE 'SCRIPT ERROR|加载失败|Failed to load script|Parse Error' "$CHECKLOG"; then
  echo ""
  echo "!! 有脚本加载失败"
  grep -E 'Failed to load script|Parse Error|SCRIPT ERROR' "$CHECKLOG" | head -12
  code=1
fi

# 100 第 1 步：仓库里的作者 JSON 与导入产出的 .tres 必须一致 —— 改了 JSON 忘跑导入，这里当场红
CONTENTLOG="${TMPDIR:-/tmp}/godot_check_content.log"
"$GODOT" --headless --path "$ROOT" --script res://tools/check_content.gd >"$CONTENTLOG" 2>&1
if [ "$?" -ne 0 ] || grep -q 'SCRIPT ERROR' "$CONTENTLOG" || ! grep -q '内容一致' "$CONTENTLOG"; then
  echo ""
  echo "!! 作者 JSON 与 .tres 对不上（跑 tools/import_content.gd）"
  grep -E '✗|不一致|SCRIPT ERROR' "$CONTENTLOG" | head -12
  code=1
fi

# 静态警告必须是 0：引擎只在连着调试器时才报，上面几步都看不到，别的合并带进来的就这样漏进主干。
# 只跑一部分套件时不查（那是改到一半的快回路）
if [ "${#patterns[@]}" = 0 ] && [ -z "${SKIP_WARNINGS:-}" ]; then
  WARNLOG="${TMPDIR:-/tmp}/godot_warnings_summary.log"
  GODOT="$GODOT" bash "$ROOT/tools/warnings.sh" >"$WARNLOG" 2>&1
  wcode=$?
  if [ "$wcode" -ne 0 ]; then
    echo ""
    if [ "$wcode" -eq 3 ]; then
      echo "!! GDScript 静态警告不是 0，判为失败"
    else
      echo "!! 静态警告没收成（tools/warnings.sh 退出码 $wcode），判为失败"
    fi
    head -20 "$WARNLOG"
    code=1
  fi
fi

echo "EXIT=$code"
exit $code
