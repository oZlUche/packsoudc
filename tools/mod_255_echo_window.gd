## MOD-255：元素回响的触发窗口与补层对照（现有通用回响 + 真实灼伤 / 寒冷 / 剧毒，原 BattleSim.run_context）。每组同种子、同对手，只改本方那一件放什么。
##
##     godot --headless --path . --script res://tools/mod_255_echo_window.gd -- --out [out.md]
extends SceneTree

const E := preload("res://tests/battle/test_mod_255_echo.gd")
const S := preload("res://tests/battle/test_status_synergy.gd")


func _row(name: String, r: Dictionary) -> String:
	var echo: Variant = r["echo"]
	var e := "—"
	if echo is Dictionary:
		var re: PackedStringArray = []
		for x in echo["reactions"]:
			re.append("%s×%d" % [String(x["reaction"]), int(x["stacks"])])
		e = "请求 %d · 前 %d（同刻被吃 %d）· 补 %d · 后 %d%s" % [int(echo["requested"]), int(echo["before"]), int(echo["lost_before"]), int(echo["added"]), int(echo["after"]),
			" · 反应 " + "、".join(re) if not re.is_empty() else ""]
	return "| %s | %.1f | #%d | %s | %s | %s | %s | %s | %.1f | %s | %s | %s |" % [name, float(r["at"]) / StatMath.ONE, int(r["seq"]), str(r["applier"]), String(r["buff"]),
		String(r["element"]) if String(r["element"]) != "" else "（非元素）", "回响自己" if bool(r["from_echo"]) else "原印 +%d" % int(r["orig"]),
		String(r["outcome"]), float(r["ready_at"]) / StatMath.ONE, e, String(r["why"]) if String(r["why"]) != "" else "—", str(r["net"])]


func _init() -> void:
	var path := ""
	var args := OS.get_cmdline_user_args()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		path = args[at + 1]
	var sec := float(LevelRules.load_rules().echo_seconds)
	var scorch := E._b("scorch")
	var groups := [
		["A 每秒灼伤 1（打 18 秒）", E._ctx([], [S._apply(scorch, 1)], 1.0), 18.0],
		["B 同 A，「重」两张", E._ctx([], [S._apply(scorch, 1)], 1.0, 100000.0, 2), 10.0],
		["C 开战灼伤 1；到点灼伤 2 + 寒冷 1", E._ctx([S._apply(scorch, 1)], [S._apply(scorch, 2), S._apply(E._b("chill"), 1)], sec), sec + 0.5],
		["D 开战灼伤 1；到点灼伤 1 + 寒冷 3", E._ctx([S._apply(scorch, 1)], [S._apply(scorch, 1), S._apply(E._b("chill"), 3)], sec), sec + 0.5],
		["E 开战灼伤 1；到点剧毒 1 + 灼伤 1", E._ctx([S._apply(scorch, 1)], [S._apply(E._b("virulent"), 1), S._apply(scorch, 1)], sec), sec + 0.5],
		["F 开战灼伤 1；到点灼伤 1 + 一击打死（对手 500 血）", E._ctx([S._apply(scorch, 1)], [S._apply(scorch, 1), S._flat(99999.0)], sec, 500.0), sec + 0.5],
	]
	var lines: PackedStringArray = ["# MOD-255 元素回响的触发窗口与补层", "",
		"回响 = 现有 LevelModule.echo_def（%d 秒、不吃急速、每次 1 层，「重」每张 +1）。工具：`tools/mod_255_echo_window.gd`。" % int(sec), "",
		"| 组 | 秒 | 触发事件 | 施加方 | 印 | 元素 | 来源 | 结果 | 就绪 | 回响 | 没补的原因 | 净变化 |",
		"| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |"]
	var summary: PackedStringArray = ["", "| 组 | 目标身上 | 窗口（开法@起→就绪/跳过） | 对账 |", "| --- | --- | --- | --- |"]
	for g in groups:
		var ctx: BattleContext = g[1]
		var out := Mod255Echo.fight(ctx, float(g[2]))
		var rows: Array = out["rows"]
		for r in rows:
			if String(r["outcome"]) == "fired" or int(r["at"]) <= StatMath.ONE or bool(r["from_echo"]) or String(g[0]).begins_with("C") or String(g[0]).begins_with("D") or String(g[0]).begins_with("E") or String(g[0]).begins_with("F"):
				lines.append(_row(String(g[0]).substr(0, 1), r))
		var marks: PackedStringArray = []
		for b in ctx.sides[1].buffs:
			marks.append("%s %d" % [String(b.def.id), b.stacks])
		var win: PackedStringArray = []
		for x in Mod255Echo.windows(rows, String(out["watch"][0]["key"])):
			win.append("%s@%.0f→%.0f/%d" % [String(x["opened_by"]), float(x["opened_at"]) / StatMath.ONE, float(x["ready_at"]) / StatMath.ONE, int(x["skipped"])])
		var bad := Mod255Echo.check(rows, out["watch"])
		summary.append("| %s | %s%s | %s | %s |" % [g[0], "、".join(marks) if not marks.is_empty() else "—", "（倒下）" if ctx.sides[1].dead else "", "；".join(win), "无差" if bad.is_empty() else "；".join(bad)])
	lines.append("")
	lines.append("A / B 只列开窗口那一下、出手的和回响自己那几下；其余组全列。")
	lines.append_array(summary)
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit()
