#!/usr/bin/env bash
# 收齐全项目的 GDScript 静态警告（引擎只在连着调试器时才报，无头跑测试看不到）。
#
#   bash tools/warnings.sh [out.jsonl]
#
# 开一个假调试器（tools/warnings_collector.gd），再用 --remote-debug 把全项目脚本加载一遍（tools/check_scripts.gd），
# 警告一行一条 JSON 落到 out.jsonl（默认 /tmp/godot_warnings.jsonl），末尾按类别汇总。
# 临时写一份 override.cfg 放开调试器的每秒上限（默认 400 条 / 秒，超了会丢），跑完就删。
# 退出码：0 = 0 条；3 = 有警告；1 = 没收成（收集器没起来 / 没连上）；2 = 已有 override.cfg。tools/test.sh 全量跑的末尾会调它。
set -u
OUT="${1:-${TMPDIR:-/tmp}/godot_warnings.jsonl}"
PORT="${WARN_PORT:-6009}"
. "$(dirname "${BASH_SOURCE[0]}")/_godot.sh"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [ -e "$ROOT/override.cfg" ]; then
  echo "已有 override.cfg，不覆盖；先挪开再跑" >&2
  exit 2
fi
trap 'rm -f "$ROOT/override.cfg"' EXIT     # 半路被杀也收掉，不然下一次会被上面那道检查挡住
printf '[network]\nlimits/debugger/max_warnings_per_second=100000\nlimits/debugger/max_errors_per_second=100000\nlimits/debugger/max_chars_per_second=10000000\n' > "$ROOT/override.cfg"
"$GODOT" --headless --path "$ROOT" --import >"$OUT.import.log" 2>&1     # 新进来的资源没导入时收集器起不来，下面会把「没收到」当成 0 条
rm -f "$OUT"
WARN_OUT="$OUT" WARN_PORT="$PORT" "$GODOT" --headless --path "$ROOT" --script res://tools/warnings_collector.gd >"$OUT.collector.log" 2>&1 &
CPID=$!
for _ in $(seq 60); do [ -e "$OUT" ] && break; sleep 1; done     # 收集器一起来就建这个文件；机器忙时不止 3 秒
sleep 1
"$GODOT" --headless --path "$ROOT" --remote-debug "tcp://127.0.0.1:$PORT" --script res://tools/check_scripts.gd >"$OUT.client.log" 2>&1
wait $CPID
CSTATUS=$?
rm -f "$ROOT/override.cfg"
if [ "$CSTATUS" -ne 0 ] || grep -q '_try_connect' "$OUT.client.log"; then
  echo "收集器没跑起来或没连上，这次的结果不算数；看 $OUT.collector.log 和 $OUT.client.log" >&2
  exit 1
fi
PY="$(command -v python3 || command -v python || true)"
if [ -z "$PY" ]; then     # 没有 python：只数行，不分类
  N="$(grep -c . "$OUT")"
  echo "共 $N 条"
  cat "$OUT"
  [ "$N" -eq 0 ] && exit 0
  exit 3
fi
"$PY" - "$OUT" <<'PY'
import json, sys, collections
rows = [json.loads(l) for l in open(sys.argv[1], encoding="utf-8") if l.strip()]
by = collections.Counter(r[7] for r in rows)
print("共 %d 条" % len(rows))
for code, n in by.most_common():
    print("%5d  %s" % (n, code))
for r in sorted(rows, key=lambda r: (r[4], r[6])):
    print("%s:%d  %s  %s" % (r[4], r[6], r[7], r[8]))
sys.exit(3 if rows else 0)
PY
