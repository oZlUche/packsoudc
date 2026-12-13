#!/usr/bin/env bash
# P04（Codex 复验 P04-1 / A2、A12）：用真实导入命令逐例注入非法的词条规则表，证明
#   退出码非零、报告点名字段和原因、没有 SCRIPT ERROR、没写资产；合法配置连续导入两次无差异。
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
# 先让 worktree 有一次正常导入（.godot 缓存），也作为第一次合法导入
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . --script res://tools/import_content.gd >"$OUT/good_1.log" 2>&1
echo "good_1 exit=$? $(grep -c 'SCRIPT ERROR' "$OUT/good_1.log") script errors; $(grep -o '导入成功.*' "$OUT/good_1.log")"
git status --porcelain data/ >"$OUT/good_1.diff"
"$GODOT" --headless --path . --script res://tools/import_content.gd >"$OUT/good_2.log" 2>&1
echo "good_2 exit=$? $(grep -c 'SCRIPT ERROR' "$OUT/good_2.log") script errors; diff lines after two imports: $(git status --porcelain data/ | wc -l)"
fail=0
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
	"$GODOT" --headless --path . --script res://tools/import_content.gd >"$OUT/$1.log" 2>&1
	local code=$?
	local se; se=$(grep -c 'SCRIPT ERROR' "$OUT/$1.log")
	local named="no"; grep -qF -- "$3" "$OUT/$1.log" && named="yes"
	local wrote="no"; [ -f "$SENTINEL" ] && wrote="yes"
	local line; line=$(grep -F -- "$3" "$OUT/$1.log" | head -1 | sed 's/^ *//')
	echo "$1 exit=$code script_errors=$se named=$named asset_written=$wrote | $line"
	if [ "$code" = 0 ] || [ "$se" != 0 ] || [ "$named" != yes ] || [ "$wrote" != no ]; then fail=1; fi
	git checkout -q -- "$SENTINEL" 2>/dev/null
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
git checkout -q -- "$RULES"
"$GODOT" --headless --path . --script res://tools/import_content.gd >"$OUT/good_3.log" 2>&1
echo "good_3 (restored) exit=$? diff lines: $(git status --porcelain data/ | wc -l)"
echo "RESULT $([ $fail = 0 ] && echo PASS || echo FAIL)"
exit $fail
