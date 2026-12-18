## MOD-136 科技上交区拖入与退件的对照表（真 GameFlow、真科技 hauling 1 → 2 级要绳卷 ×2；跑完删掉临时存档）：
##     godot --headless --path . --script res://tools/mod_136_research_drop.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_136/mod136_research_drop.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod136_tool"
const TECH := &"hauling"
const SEED := 20261836


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	Support.cleanup(PREFIX)
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _add(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(inst, true)
	return inst


## 一行：仓库里绳卷 ×3（「那卷」= 第 1 卷），hauling 1 级。拿起第 1 卷 → 报价 → 中间改一处 → 放下（可连发两次）
static func _row(tag: String, change: Callable, cfg: Dictionary = {}, twice: bool = false) -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.meta.tech_levels["endurance"] = 1
	f.meta.tech_levels[String(TECH)] = 1
	var ropes := [_add(f, &"rope_coil"), _add(f, &"rope_coil"), _add(f, &"rope_coil")]
	var g := Q.new(H.new(f, K.snapshot(cfg)))
	g.lift((ropes[0] as ItemInstance).uid)
	var q := g.quote(TECH)
	var ctx := {"f": f, "g": g, "ropes": ropes}
	change.call(ctx)
	var r: Dictionary = g.drop(q["ticket"], "r")
	if twice:
		f.newer_slot = 0
		r = g.drop(q["ticket"], "r")
	var res := "成" if bool(r["ok"]) else String(r["why"])
	if bool(r["ok"]) and bool(r["replay"]):
		res = "成（重放）"
	if bool(r["ok"]) and not bool(r["saved"]):
		res += "，未写盘"
	var back := String(r["back"]) if String(r["back"]) != "" else "—"
	var line := "| %s | %s | %s | %d | %s | %d |" % [tag, res, back,
		TechService.deposited(f.meta, TECH, &"rope_coil"),
		"在" if f.meta.warehouse.has_item((ropes[0] as ItemInstance).uid) else "不在", g.stranded.size()]
	Support.cleanup(PREFIX)
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 放下 | 退回 | 已交绳 | 那卷在仓库 | 待处理 |", "|---|---|---|---|---|---|"]
	var none := func(_c: Dictionary) -> void: pass
	rows.append(_row("拖入 1 卷绳", none))
	rows.append(_row("同请求号重发", none, {}, true))
	var swap := func(c: Dictionary) -> void:
		var g: Mod136ResearchDrop = c["g"]
		g.cancel()
		g.lift((c["ropes"][1] as ItemInstance).uid)
	rows.append(_row("撤销后拿同名另一卷", swap))
	var moved := func(c: Dictionary) -> void:
		var g: Mod136ResearchDrop = c["g"]
		var held := g.holding()
		g.cancel()
		g.lift((c["ropes"][1] as ItemInstance).uid)
		g.drop(g.quote(TECH)["ticket"], "other")
		g.lift(held)
	rows.append(_row("报价后进度变了", moved))
	var full := func(c: Dictionary) -> void:
		var g: Mod136ResearchDrop = c["g"]
		var held := g.holding()
		g.cancel()
		for i in [1, 2]:
			g.lift((c["ropes"][i] as ItemInstance).uid)
			g.drop(g.quote(TECH)["ticket"], "full%d" % i)
		g.lift(held)
	rows.append(_row("已交满", full))
	rows.append(_row("研究关停", none, {K.TECH_RESEARCH: false}))
	var lv := func(c: Dictionary) -> void: (c["f"] as GameFlow).meta.tech_levels[String(TECH)] = 2
	rows.append(_row("报价后升了级", lv))
	var taken := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		var g: Mod136ResearchDrop = c["g"]
		var guard := 0
		while guard < 4000:
			var fill := ItemInstance.create(f.items.get_def(&"rope_coil"), 0)
			fill.uid = f.meta.allocate_uid()
			if not f.meta.warehouse.try_add(fill, true):
				break
			guard += 1
		g.host.snap = K.snapshot({K.TECH_RESEARCH: false})
	rows.append(_row("仓库满后研究关停", taken))
	var ro := func(c: Dictionary) -> void: (c["f"] as GameFlow).newer_slot = 1
	rows.append(_row("写盘失败", ro))
	rows.append(_row("写盘失败后同号重试", ro, {}, true))
	return "\n".join(rows)
