## MOD-78 卸货开关前后表（只读，不存档、不碰真实一局）：
##     godot --headless --path . --script res://tools/mod_78_unload_block.gd -- --out table.md
## 原 A2 四个场景 × 开 / 关 / 坏值的格挡与漏过；演练里选定后的复核（换件、卸下、同名捡回、换趟、禁用、存读两轮）。退出码 0。
extends SceneTree

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")

const SCENES := ["a2_unload", "a2_unload_fight", "a2_edges", "a2_both"]
const CFGS := [["开", {}], ["关", {"guard.unload": false}], ["坏值", {"guard.unload": "x"}]]


static func _blocks(out: Dictionary) -> String:
	var rows: Array[String] = []
	for h in out["taken"]:
		rows.append("%.2f:%d" % [StatMath.to_float(int(h["t"])), int(StatMath.to_float(int(h["block"])))])
	return " ".join(rows.slice(0, 4))


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path := ""
	var i := args.find("--out")
	if i >= 0 and i + 1 < args.size():
		path = args[i + 1]
	var lines: Array[String] = ["# MOD-78 卸货开关前后表", "", "## 原 A2 场景（时间:格挡，前 4 下）", "",
		"| 场景 | 开关 | 卸 | 跳过原因 | s4 格挡 | 03P4 格挡 | 格挡 | 漏过 | 与原版 |", "|---|---|---|---|---|---|---|---|---|"]
	for s in SCENES:
		for c in CFGS:
			var cfg := Mod78Config.from(c[1])
			var out := Mod78Unload.play(s, cfg, {})
			var raw := F.play(s) if cfg.on(Mod78Keys.UNLOAD) else F.play(s, {"s4": ""})
			var d := out.duplicate(true)
			d.erase("m78")
			lines.append("| %s | %s | %s | %s | %d | %d | %s | %.1f | %s |" % [s, c[0], out["m78"]["s4"], out["m78"]["skip"],
				int(out["plan"]["s4_block"]), int(out["plan"]["p4_block"]), _blocks(out), StatMath.to_float(F.through(out)),
				"一致" if JSON.stringify(d) == JSON.stringify(raw) else "不同"])
	lines.append_array(["", "## 演练里选定后开打复核（03P4 + 03S4，敌人取 a2_edges）", "",
		"| 步骤 | 卸 | 跳过原因 | 格挡 | 携带件数 | 负重 |", "|---|---|---|---|---|---|"])
	var p := P.open(["03P4", "03S4"])
	var box := {"cfg": Mod78Config.from({})}     # lambdas capture locals by value: keep the config in a dict
	var st := Mod78Unload.new_state()
	var steps: Array = [
		["选钢锭", func() -> void: Mod78Unload.choose(p, box["cfg"], st, "steel")],
		["换成铁矿", func() -> void: Mod78Unload.choose(p, box["cfg"], st, "ore")],
		["卸下铁矿", func() -> void: p.drop("ore")],
		["捡回铁矿（同名）", func() -> void: p.pick("ore")],
		["重选铁矿", func() -> void: Mod78Unload.choose(p, box["cfg"], st, "ore")],
		["存读两轮", func() -> void:
			for k in 2:
				var got := Mod78Run.restore(JSON.parse_string(JSON.stringify(Mod78Run.save(p, box["cfg"], st))))
				p.record = (got[0] as P07BrutusLoadPractice).record
				st["bind"] = (got[2] as Dictionary)["bind"]],
		["关开关", func() -> void: box["cfg"] = Mod78Config.from({"guard.unload": false})],
		["开回、换趟", func() -> void:
			box["cfg"] = Mod78Config.from({})
			p.next_chapter()],
	]
	for row in steps:
		(row[1] as Callable).call()
		var out := Mod78Unload.fight(p, box["cfg"], st, "a2_edges")
		lines.append("| %s | %s | %s | %s | %d | %d |" % [row[0], out["m78"]["s4"], out["m78"]["skip"], _blocks(out), p.carried().size(), p.weight()])
	var text := "\n".join(lines) + "\n"
	if path != "":
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(text)
		f.close()
	print(text)
	quit(0)
