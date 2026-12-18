## MOD-129 锻造成功与配方委托记账的对照表（真 GameFlow、真配方、真委托「照抄也要做得出」；跑完删掉临时存档）：
##     godot --headless --path . --script res://tools/mod_129_forge_credit.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const HB := preload("res://core/run/mod_129/mod129_forge_host.gd")
const C := preload("res://core/run/mod_129/mod129_forge_credit.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod129_tool"
const SWORD := &"smith_shortsword"
const HAMMER := &"smith_warhammer"
const CID := "society_copy_recipe"
const SEED := 20261829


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


static func _flow(sets: int) -> GameFlow:
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	Support.pass_tutorials(f)
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 1000
	f.meta.facility_levels[Smithy.ID] = 1
	f.meta.commissions.entries[CID] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "pick": String(SWORD),
		"times": 0, "seq": 1}
	for i in sets:
		for id in [&"iron_ore", &"iron_ore", &"hardwood_plank", &"oak_log"]:
			var inst := ItemInstance.create(f.items.get_def(id), 0)
			inst.uid = f.meta.allocate_uid()
			f.meta.warehouse.try_add(inst, true)
	return f


static func _state(f: GameFlow) -> String:
	var e := f.meta.commissions.entry(StringName(CID))
	return "%s · 进度 %d · 来源键 %d" % [String(e.get("state", "")), int(e.get("progress", 0)), (e.get("keys", []) as Array).size()]


static func _swords(f: GameFlow) -> int:
	return f.meta.warehouse.items().filter(func(i) -> bool: return (i as ItemInstance).def.id == &"shortsword").size()


static func _do(g: Mod129ForgeCredit, id: StringName, req: String) -> String:
	var p := g.preview(id)
	if not bool(p["ok"]):
		return String(p["why"])
	var r := g.confirm(p["ticket"], req)
	if not bool(r["ok"]):
		return String(r["why"])
	return "%s，记 %d 行%s" % [String(id).trim_prefix("smith_"), (r["credit_rows"] as Array).size(), "" if bool(r["saved"]) else "，未写盘"]


static func _line(tag: String, steps: Array, f: GameFlow) -> String:
	return "| %s | %s | %s | %d | %d |" % [tag, " → ".join(steps), _state(f), 1000 - f.meta.funds, _swords(f)]


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 逐步 | 委托 | 扣钱 | 短剑 |", "|---|---|---|---|---|"]
	var save_uid := ItemInstance._next_uid
	var f := _flow(1)
	var raw := f.forge(SWORD)
	rows.append(_line("原 GameFlow.forge（对照）", ["shortsword：" + ("成" if raw == "" else raw)], f))
	f = _flow(1)
	rows.append(_line("本卡：指定配方", [_do(C.new(HB.new(f, K.snapshot())), SWORD, "a")], f))
	f = _flow(3)
	var g := C.new(HB.new(f, K.snapshot()))
	rows.append(_line("非目标配方、再同配方两件", [_do(g, HAMMER, "h"), _do(g, SWORD, "s1"), _do(g, SWORD, "s2")], f))
	f = _flow(2)
	var off := C.new(HB.new(f, K.snapshot({K.COMMISSIONS: false})))
	var on := C.new(HB.new(f, K.snapshot()))
	rows.append(_line("关委托锻造、重开再造", ["关：" + _do(off, SWORD, "o1"), "开：" + _do(on, SWORD, "o2")], f))
	f = _flow(0)
	g = C.new(HB.new(f, K.snapshot()))
	var s: Array = ["缺料：" + _do(g, SWORD, "r1")]
	var inst_ids := [&"iron_ore", &"iron_ore", &"hardwood_plank"]
	for id in inst_ids:
		var x := ItemInstance.create(f.items.get_def(id), 0)
		x.uid = f.meta.allocate_uid()
		f.meta.warehouse.try_add(x, true)
	s.append("补料重试：" + _do(g, SWORD, "r1"))
	rows.append(_line("失败重试", s, f))
	f = _flow(1)
	g = C.new(HB.new(f, K.snapshot()))
	var p := g.preview(SWORD)
	f.newer_slot = 1
	var r := g.confirm(p["ticket"], "u")
	f.newer_slot = 0
	var again := g.confirm(p["ticket"], "u")
	rows.append(_line("已造未写、同号重试", ["%s" % ("已造未写" if bool(r["ok"]) and not bool(r["saved"]) else "?"),
		"重试：%s" % ("重放并写盘" if bool(again["replay"]) and bool(again["saved"]) else "?")], f))
	f = _flow(1)
	g = C.new(HB.new(f, K.snapshot()))
	p = g.preview(SWORD)
	g.confirm(p["ticket"], "v")
	var g2 := C.new(HB.new(f, K.snapshot()))
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	f.meta = MetaSave.read(f.items, f.meta_path, f.meta_rules)
	var rp := g2.confirm(JSON.parse_string(JSON.stringify(p["ticket"])), "v")
	rows.append(_line("读回后回放", ["造一件", "读回", "同号：%s" % ("重放" if bool(rp["replay"]) else String(rp["why"]))], f))
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)
