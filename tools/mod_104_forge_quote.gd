## MOD-104 锻造用料与粉尘报价的对照表（真 GameFlow 仓库、真配方 smith_shortsword，跑完删掉临时存档）：
##     godot --headless --path . --script res://tools/mod_104_forge_quote.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_104/mod104_forge_quote.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod104_tool"
const SWORD := &"smith_shortsword"
const SEED := 20261804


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


## 一行：[param n_ore] 块铁矿（默认三块）、一块硬木板、余额 1000、尘 100（打造过）。报价 → 中间改一处 → 确认（可连发两次）
static func _row(tag: String, dust: Dictionary, manual: bool, change: Callable, cfg: Dictionary = {}, twice: bool = false,
		n_ore: int = 3) -> String:
	var save_uid := ItemInstance._next_uid
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.dust = 100
	f.meta.facility_levels[Smithy.ID] = 1
	f.meta.mark_forged(SWORD)
	var ores: Array = []
	for i in n_ore:
		ores.append(_add(f, &"iron_ore"))
	var plank := _add(f, &"hardwood_plank")
	var g := Q.new(H.new(f, K.snapshot()))
	var picks := {"iron_ore": [ores[1].uid, ores[2].uid], "hardwood_plank": [plank.uid]} if manual else {}
	var p := g.preview(SWORD, dust, picks)
	var ctx := {"f": f, "ores": ores, "p": p}
	change.call(ctx)
	var g2: Mod104ForgeQuote = Q.new(H.new(f, K.snapshot(cfg))) if not cfg.is_empty() else g
	var funds0 := f.meta.funds
	var dust0 := f.meta.dust
	var r := g2.confirm(p["ticket"], "r") if bool(p["ok"]) else {"ok": false, "why": "—", "replay": false, "saved": false}
	if twice:
		f.newer_slot = 0
		r = g2.confirm(p["ticket"], "r")
	var swords := f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == &"shortsword").size()
	var left := f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == &"iron_ore").size()
	var res := "成" if bool(r["ok"]) else String(r["why"])
	if bool(r["ok"]) and bool(r["replay"]):
		res = "成（重放）"
	if bool(r["ok"]) and not bool(r["saved"]):
		res += "，未写盘"
	var line := "| %s | %s | %s | %d | %d | %d | %d |" % [tag, "%d 尘" % int(p["ticket"]["dust_cost"]) if bool(p["ok"]) else String(p["why"]),
		res, funds0 - f.meta.funds, dust0 - f.meta.dust, swords, left]
	Support.cleanup(PREFIX)
	ItemInstance._next_uid = save_uid
	return line


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 预览 | 确认 | 合计扣钱 | 合计扣尘 | 短剑 | 剩矿 |", "|---|---|---|---|---|---|---|"]
	var none := func(_c: Dictionary) -> void: pass
	rows.append(_row("自动选材", {}, false, none))
	rows.append(_row("手选第 2、3 块矿", {}, true, none))
	rows.append(_row("同请求号重发", {}, false, none, {}, true))
	var swap := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		var o: ItemInstance = c["ores"][0]
		f.meta.warehouse.remove(o.uid)
		_add(f, &"iron_ore")
	rows.append(_row("报价后同名替换", {}, false, swap))
	var qual := func(c: Dictionary) -> void: (c["ores"][0] as ItemInstance).set_quality(1)
	rows.append(_row("报价后选中件品质变了", {}, false, qual))
	rows.append(_row("一块矿 + 尘补一块", {"iron_ore": 1}, false, none, {}, false, 1))
	var low := func(c: Dictionary) -> void: (c["f"] as GameFlow).meta.dust = 1
	rows.append(_row("报价后尘不够", {"iron_ore": 1}, false, low, {}, false, 1))
	var poor := func(c: Dictionary) -> void: (c["f"] as GameFlow).meta.funds = 39
	rows.append(_row("报价后钱不够", {}, false, poor))
	var full := func(c: Dictionary) -> void:
		var f: GameFlow = c["f"]
		for i in 4000:
			var x := ItemInstance.create(f.items.get_def(&"oak_log"), 0)
			x.uid = f.meta.allocate_uid()
			if not f.meta.warehouse.try_add(x, true):
				break
	rows.append(_row("报价后仓满", {}, false, full))
	var ro := func(c: Dictionary) -> void: (c["f"] as GameFlow).newer_slot = 1
	rows.append(_row("写盘失败", {}, false, ro))
	rows.append(_row("写盘失败后同号重试", {}, false, ro, {}, true))
	rows.append(_row("关锻造后确认", {}, false, none, {K.SMITHY: false}))
	rows.append(_row("关炼金仍用尘", {"iron_ore": 1}, false, none, {K.ALCHEMY: false}, false, 1))
	rows.append(_row("关补箭", {}, false, none, {K.FLETCHING: false}))
	return "\n".join(rows)
