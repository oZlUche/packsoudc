## MOD-109 科技研究投料与升级的对照表（真 GameFlow、真科技 hauling 1 → 2 级：兽皮 ×1、绳卷 ×2、700 币；跑完删掉临时存档）：
##     godot --headless --path . --script res://tools/mod_109_research.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_109/mod109_research.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod109_tool"
const TECH := &"hauling"
const SEED := 20261809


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


## 一行：仓库里兽皮 ×1、绳卷 ×3，hauling 1 级，余额 1000。[param pre] 个料先交好；
## kind = "submit"（报第 1 卷绳）或 "upgrade"；报价 → 中间改一处 → 确认（可连发两次）
static func _row(tag: String, kind: String, pre: int, change: Callable, cfg: Dictionary = {}, twice: bool = false) -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.meta.funds = 1000
	f.meta.tech_levels["endurance"] = 1
	f.meta.tech_levels[String(TECH)] = 1
	var hide := _add(f, &"beast_hide")
	var ropes := [_add(f, &"rope_coil"), _add(f, &"rope_coil"), _add(f, &"rope_coil")]
	var g := Q.new(H.new(f, K.snapshot()))
	var order := [hide, ropes[1], ropes[2]]
	for i in pre:
		g.confirm_submit(g.quote_submit(TECH, (order[i] as ItemInstance).uid)["ticket"], "pre%d" % i)
	var q := g.quote_submit(TECH, ropes[0].uid) if kind == "submit" else g.quote_upgrade(TECH)
	var ctx := {"f": f, "g": g, "ropes": ropes}
	change.call(ctx)
	var g2: Mod109Research = Q.new(H.new(f, K.snapshot(cfg))) if not cfg.is_empty() else g
	var funds0 := f.meta.funds
	var held0 := f.meta.warehouse.items().size()
	var r := {"ok": false, "why": String(q["why"]), "replay": false, "saved": false}
	if bool(q["ok"]):
		r = g2.confirm_submit(q["ticket"], "r") if kind == "submit" else g2.confirm_upgrade(q["ticket"], "r")
		if twice:
			f.newer_slot = 0
			r = g2.confirm_submit(q["ticket"], "r") if kind == "submit" else g2.confirm_upgrade(q["ticket"], "r")
	var res := "成" if bool(r["ok"]) else String(r["why"])
	if bool(r["ok"]) and bool(r["replay"]):
		res = "成（重放）"
	if bool(r["ok"]) and not bool(r["saved"]):
		res += "，未写盘"
	var dep: Dictionary = f.meta.tech_deposits.get(String(TECH), {})
	var line := "| %s | %s | %d | %s | %d | %d |" % [tag, res, TechService.level(f.meta, TECH),
		"兽皮 %d · 绳 %d" % [int(dep.get("beast_hide", 0)), int(dep.get("rope_coil", 0))], held0 - f.meta.warehouse.items().size(),
		funds0 - f.meta.funds]
	Support.cleanup(PREFIX)
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 确认 | 等级 | 已交 | 合计少件 | 合计扣钱 |", "|---|---|---|---|---|---|"]
	var none := func(_c: Dictionary) -> void: pass
	rows.append(_row("交 1 卷绳", "submit", 0, none))
	rows.append(_row("同请求号重发", "submit", 0, none, {}, true))
	var used := func(c: Dictionary) -> void:
		var g: Mod109Research = c["g"]
		var r0: ItemInstance = c["ropes"][0]
		g.confirm_submit(g.quote_submit(TECH, r0.uid)["ticket"], "first")
	rows.append(_row("同一件已交过、新请求号", "submit", 0, used))
	var swap := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		f.meta.warehouse.remove((c["ropes"][0] as ItemInstance).uid)
		_add(f, &"rope_coil")
	rows.append(_row("报价后同名替换", "submit", 0, swap))
	var moved := func(c: Dictionary) -> void:
		var g: Mod109Research = c["g"]
		var r1: ItemInstance = c["ropes"][1]
		g.confirm_submit(g.quote_submit(TECH, r1.uid)["ticket"], "other")
	rows.append(_row("报价后进度变了", "submit", 0, moved))
	rows.append(_row("关研究后交料", "submit", 0, none, {K.TECH_RESEARCH: false}))
	rows.append(_row("料没齐就升", "upgrade", 1, none))
	rows.append(_row("补齐后关研究再升", "upgrade", 3, none, {K.TECH_RESEARCH: false}))
	var poor := func(c: Dictionary) -> void: (c["f"] as GameFlow).meta.funds = 699
	rows.append(_row("报价后钱不够", "upgrade", 3, poor))
	rows.append(_row("补齐后升级", "upgrade", 3, none))
	var up := func(c: Dictionary) -> void:
		var g: Mod109Research = c["g"]
		g.confirm_upgrade(g.quote_upgrade(TECH)["ticket"], "first")
	rows.append(_row("旧级别请求（已升过）", "upgrade", 3, up))
	var ro := func(c: Dictionary) -> void: (c["f"] as GameFlow).newer_slot = 1
	rows.append(_row("升级写盘失败", "upgrade", 3, ro))
	rows.append(_row("写盘失败后同号重试", "upgrade", 3, ro, {}, true))
	return "\n".join(rows)
