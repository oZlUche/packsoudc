#!/usr/bin/env bash
# P04（Codex 复验 P04-1 / A2、A12；8642eefc3 再补）：用真实导入命令逐例注入非法的词条规则表，证明
#   退出码非零、报告点名字段和原因、没有 SCRIPT ERROR、没写任何产物（data/ 下除 authoring 外没有文件被新写或改动，
#   哨兵 lone_king_pack.tres 删掉后没被重建）；合法配置（含空候选池、只给一种主属性）退出 0；连续导入两次无差异。
#   任何一条合法导入失败、出脚本错误或有产物差异，整个脚本都非零退出。
# 在临时 git worktree 里跑，不碰当前检出。用法：bash tools/p04_affix_import_cases.sh [输出目录]
set -u
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="${1:-${TMPDIR:-/tmp}/p04_affix_import}"
GODOT="${GODOT:-godot}"
mkdir -p "$OUT"
WT="$(mktemp -d "${TMPDIR:-/tmp}/p04wt.XXXXXX")"
git -C "$ROOT" worktree add -q --detach "$WT" HEAD || exit 2
trap 'git -C "$ROOT" worktree remove --force "$WT" >/dev/null 2>&1' EXIT
RULES="data/authoring/balance/affix_rules.json"
SENTINEL="data/items/lone_king_pack.tres"
cd "$WT"
fail=0
# 先让 worktree 有一次正常的引擎导入（.godot 缓存、类名表）。b9d231d9f：查退出码和日志 ——
# 缓存缺新类型时后面的导入会报「找不到类型」，不能当成成功
"$GODOT" --headless --path . --import >"$OUT/engine_import.log" 2>&1
icode=$?
ise=$(grep -c 'SCRIPT ERROR\|Parse Error\|Could not find type\|Identifier .* not declared' "$OUT/engine_import.log")
echo "engine_import exit=$icode script_errors=$ise"
if [ "$icode" != 0 ] || [ "$ise" != 0 ]; then fail=1; echo "  !! 引擎导入失败（$OUT/engine_import.log）"; grep -m5 'SCRIPT ERROR\|Parse Error\|Could not find type' "$OUT/engine_import.log"; fi
# 合法导入：退出 0、0 脚本错误、有「导入成功」、data/ 下除 [param $2]（这一例改过的输入文件，可空）外产物零差异
good() {
	"$GODOT" --headless --path . --script res://tools/import_content.gd >"$OUT/$1.log" 2>&1
	local code=$?
	local se; se=$(grep -c 'SCRIPT ERROR\|Parse Error\|Could not find type' "$OUT/$1.log")
	local ok="no"; grep -q '导入成功' "$OUT/$1.log" && ok="yes"
	local diff
	if [ -n "${2:-}" ]; then diff=$(git status --porcelain data/ -- ":(exclude)$2" | wc -l); else diff=$(git status --porcelain data/ | wc -l); fi
	echo "$1 exit=$code script_errors=$se success_line=$ok diff_lines=$diff${2:+ (excluding input $2)} | $(grep -o '导入成功.*' "$OUT/$1.log")"
	if [ "$code" != 0 ] || [ "$se" != 0 ] || [ "$ok" != yes ]; then fail=1; echo "  !! $1 合法导入失败"; fi
	if [ "$diff" != 0 ]; then fail=1; echo "  !! $1 产物差异 $diff 行"; git status --porcelain data/ | head -5; fi
}
good good_1 ""
git status --porcelain data/ >"$OUT/good_1.diff"
good good_2 ""
run_case() {   # $1 名字  $2 python 改法（d 是规则表）  $3 报告里必须出现的定位
	git checkout -q -- "$RULES"
	python3 - "$RULES" "$2" <<'PY'
import json, sys
p, code = sys.argv[1], sys.argv[2]
d = json.load(open(p, encoding='utf-8'))
exec(code)
open(p, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=2))
PY
	rm -f "$SENTINEL"
	touch "$OUT/.marker"; sleep 1
	"$GODOT" --headless --path . --script res://tools/import_content.gd >"$OUT/$1.log" 2>&1
	local code=$?
	local se; se=$(grep -c 'SCRIPT ERROR' "$OUT/$1.log")
	local named="no"; grep -qF -- "$3" "$OUT/$1.log" && named="yes"
	local wrote="no"; [ -f "$SENTINEL" ] && wrote="yes"
	# 全部产物：data/ 下除 authoring（输入）外，导入之后有没有任何文件被新写 / 改动
	local touched; touched=$(find data -path data/authoring -prune -o -type f -newer "$OUT/.marker" -print | wc -l)
	local line; line=$(grep -F -- "$3" "$OUT/$1.log" | head -1 | sed 's/^ *//')
	echo "$1 exit=$code script_errors=$se named=$named sentinel_rewritten=$wrote products_touched=$touched | $line"
	if [ "$code" = 0 ] || [ "$se" != 0 ] || [ "$named" != yes ] || [ "$wrote" != no ] || [ "$touched" != 0 ]; then fail=1; echo "  !! $1 不合格"; fi
	git checkout -q -- "$SENTINEL" 2>/dev/null
}
# 合法变体：只改规则表，导入要成功；产物只排除这份输入文件，其余照查零差异（b9d231d9f），跑完恢复到 HEAD
run_good() {   # $1 名字  $2 python 改法
	git checkout -q -- "$RULES"
	python3 - "$RULES" "$2" <<'PY'
import json, sys
p, code = sys.argv[1], sys.argv[2]
d = json.load(open(p, encoding='utf-8'))
exec(code)
open(p, 'w', encoding='utf-8').write(json.dumps(d, ensure_ascii=False, indent=2))
PY
	good "$1" "$RULES"
	git checkout -q -- "$RULES" data/
	git clean -fdq data/
}
run_case excludes_number      'd["candidates"]["edge"]["excludes"] = 42'          'candidates.edge.excludes'
run_case search_bags_string   'd["search_bags"] = "lone_king_pack"'                'search_bags'
run_case version_fraction     'd["version"] = 1.5'                                 'version'
run_case percent_fraction     'd["candidates"]["pct"]["percent"] = 0.5'           'candidates.pct.percent'
run_case percent_zero         'd["candidates"]["pct"]["percent"] = 0'             'candidates.pct.percent'
run_case items_not_table      'd["items"] = ["knife"]'                             'items'
run_case candidate_not_table  'd["candidates"]["flat"] = 3'                        'candidates.flat'
run_case values_not_table     'd["candidates"]["flat"]["values"] = [1]'          'candidates.flat.values'
run_case block_fraction       'd["candidates"]["flat"]["values"]["block"] = 1.5' 'candidates.flat.values.block'
run_case slots_bad_row        'd["slots_by_rarity"][2] = [3, 1]'                   'slots_by_rarity[2]'
run_case bag_not_bag          'd["search_bags"] = ["lone_king_pack", "knife"]'     "search_bags[1] 'knife'"
run_case complex_not_bool     'd["candidates"]["edge"]["complex"] = "yes"'        'candidates.edge.complex'
# 8642eefc3：声明了 pct 却没写 percent；flat / edge / room 没写 values；不认识的候选 id
run_case pct_no_percent       'del d["candidates"]["pct"]["percent"]'              'candidates.pct.percent'
run_case flat_no_values       'del d["candidates"]["flat"]["values"]'              'candidates.flat.values'
run_case edge_no_values       'del d["candidates"]["edge"]["values"]'              'candidates.edge.values'
run_case room_no_values       'del d["candidates"]["room"]["values"]'              'candidates.room.values'
run_case unknown_candidate    'd["candidates"]["flatt"] = d["candidates"].pop("flat")' 'candidates.flatt'
# 合法：空候选池（一条词条也不生成）、只给一种主属性（按主属性筛：别的主属性的道具不进这条）
run_good good_empty_pool      'd["candidates"] = {}'
run_good good_one_stat        'd["candidates"]["flat"]["values"] = {"damage": 1}'
git checkout -q -- "$RULES"
good good_3 ""
echo "RESULT $([ $fail = 0 ] && echo PASS || echo FAIL)"
exit $fail
