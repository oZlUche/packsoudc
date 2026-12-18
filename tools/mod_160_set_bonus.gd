## MOD-160：套装计件与战斗效果分离的对照表（真实开局 + 测试套装；只读输出）。
##
##     godot --headless --path . --script res://tools/mod_160_set_bonus.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_160_set_bonus.gd")
const A2 := preload("res://tests/run/test_mod_08_items_a2.gd")
const K := preload("res://core/inventory/mod_08/mod08_item_keys.gd")
const M := preload("res://core/run/mod_160/mod160_sets.gd")

## [名字, 放下的件, 本趟开关, 本次编译 null/true/false, 去掉追踪器]
const CASES := [
	["差一件", ["mod160_a"], {}, null, false],
	["刚凑齐", ["mod160_a", "mod160_b"], {}, null, false],
	["刚凑齐 · 本次关", ["mod160_a", "mod160_b"], {}, false, false],
	["同名两件", ["mod160_a", "mod160_a"], {}, null, false],
	["本趟关", ["mod160_a", "mod160_b"], {K.SETS: false}, null, false],
	["本趟关 · 本次开", ["mod160_a", "mod160_b"], {K.SETS: false}, true, false],
	["词条效果关", ["mod160_a", "mod160_b"], {K.AFFIX_EFFECTS: false}, null, false],
	["无追踪器", ["mod160_a", "mod160_b"], {}, true, true],
]


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func table() -> String:
	var c := T._content()
	var lines: Array[String] = ["| 场景 | 计件 | 下一档 | 激活 | 本次给套装 | 走空追踪器 | 首件伤害 | 原编译 | 指纹一致 | 资格戳 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for cs in CASES:
		var s := T._run(c, cs[2])
		if s == null:
			lines.append("| %s | 开局失败 |||||||||" % cs[0])
			continue
		var first: ItemInstance = null
		for id in cs[1]:
			var inst := T._put(s, id)
			if first == null:
				first = inst
		var kept := s.tracker
		if cs[4]:
			s.tracker = null
		var f := M.facts(s)
		var row := T._row(f, "mod08_set")
		var host := s.compile_player(true)
		var res := M.compile(s, cs[3])
		s.tracker = kept
		var dmg := A2._dmg(res["spec"], first.uid) if res["spec"] != null and first != null else -1
		lines.append("| %s | %s | %s | %s | %s | %s | %s | %s | %s | `%s` |" % [cs[0], row.get("count", "—"), row.get("next", "—"),
			row.get("active", "—"), res["sets_on"], res["bare"], str(StatMath.to_float(dmg)) if dmg >= 0 else "—",
			"正常" if host != null else "null（空数组分支）", res["clean"], res["stamp"]])
		s.dispose()
	return "\n".join(lines) + "\n"
