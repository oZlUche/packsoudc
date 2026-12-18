## MOD-208 休息点铸牌对照表（真 GameFlow，出生点旁的休息点；隔离局档）：
##     godot --headless --path . --script res://tools/mod_208_forge_token.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 顶层文件都和之前一样（临时档用完删掉）。
extends CliTool

const Q := preload("res://core/run/mod_208/mod208_forge_token.gd")
const T := preload("res://tests/run/test_mod_208_forge_token.gd")
const S := preload("res://tests/run/flow_support.gd")
const SEED := 20262080


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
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


## 盘上局档里：铸牌几枚、三件还剩几件、炉熄没熄
static func _disk(f: GameFlow, node_id: int, uids: Array) -> String:
	var st := RunSave.read(f.items, f.enemies, f.sets, f.save_path, SaveReport.new(), f.module_switches)
	if st == null:
		return "读不出"
	var tokens := 0
	var left := 0
	for c in [st.board, st.storage]:
		for v in (c as ItemContainer).items():
			var inst := v as ItemInstance
			tokens += 1 if inst.def.id == Forge.TOKEN_ID else 0
			left += 1 if uids.has(inst.uid) else 0
	var used := NodeEvents.forge_used(st.map.get_node(node_id))
	st.dispose()
	return "牌 %d · 料 %d · %s" % [tokens, left, "熄" if used else "未熄"]


static func _mem(f: GameFlow, node: MapNode, uids: Array) -> String:
	return "牌 %d · 料 %d · %s" % [T.count(f, Forge.TOKEN_ID), T.held(f, uids).count(true), "熄" if NodeEvents.forge_used(node) else "未熄"]


static func _r(r: Variant) -> String:
	if r is Dictionary:
		var d := r as Dictionary
		return ("成" + ("（重放）" if bool(d.get("replayed", false)) else "")) if bool(d.get("ok", false)) else String(d.get("why", ""))
	return "交回一枚" if r != null else "null"


static func _case(rows: Array[String], name: String, how: String, tag: String, act: Callable) -> Dictionary:
	var got := T.rest_flow(tag)
	if got.is_empty():
		rows.append("| %s | %s | 没有休息点 | | |" % [name, how])
		return {}
	var f: GameFlow = got["f"]
	var node: MapNode = got["node"]
	var uids := T.uids_of(got["picks"])
	var reply: String = act.call(got)
	rows.append("| %s | %s | %s | %s | %s |" % [name, how, reply, _mem(f, node, uids), _disk(f, node.id, uids)])
	S.cleanup(T.PREFIX + tag)
	return got


static func _new(got: Dictionary) -> Mod208ForgeToken:
	return Q.new(got["f"])


static func _q(got: Dictionary, picks: Array, from: Array) -> Dictionary:
	var f: GameFlow = got["f"]
	return _new(got).quote(got["node"], picks, from, f.run.storage)


static func table() -> String:
	var save_uid := ItemInstance._next_uid
	var rows: Array[String] = ["| 情形 | 走法 | 回答 | 内存（牌 · 料 · 炉） | 盘上局档 |", "|---|---|---|---|---|"]
	var real := func(got: Dictionary) -> String:
		var g := _new(got)
		var q := g.quote(got["node"], got["picks"], T.boxes(got["f"]), (got["f"] as GameFlow).run.storage)
		var a := _r(g.confirm(got["node"], q["ticket"], "x"))
		return a + " / " + _r(g.confirm(got["node"], q["ticket"], "x")) + " / " + _r(g.confirm(got["node"], q["ticket"], "y"))
	_case(rows, "真实可铸 · 同号重放 · 换号再铸", "MOD-208", "t_real", real)
	_case(rows, "真实可铸", "原入口", "t_real_o", func(got: Dictionary) -> String:
		var p: Array = got["picks"]
		return _r((got["f"] as GameFlow).forge_token(got["node"], p[0], p[1], p[2], T.boxes(got["f"]))))
	var side := GridInventory.new(Vector2i(2, 2), 0, false)
	_case(rows, "错槽（原容器里没这件）", "MOD-208", "t_slot", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		return String(_q(got, got["picks"], [f.run.storage, side, f.run.storage])["why"]))
	_case(rows, "错槽（原容器里没这件）", "原入口", "t_slot_o", func(got: Dictionary) -> String:
		var p: Array = got["picks"]
		return _r((got["f"] as GameFlow).forge_token(got["node"], p[0], p[1], p[2], [side, side, side])))
	_case(rows, "重复编号（一件当三件）", "MOD-208", "t_dup", func(got: Dictionary) -> String:
		var p: Array = got["picks"]
		return String(_q(got, [p[0], p[0], p[0]], T.boxes(got["f"]))["why"]))
	_case(rows, "重复编号（一件当三件）", "原入口", "t_dup_o", func(got: Dictionary) -> String:
		var p: Array = got["picks"]
		return _r((got["f"] as GameFlow).forge_token(got["node"], p[0], p[0], p[0], T.boxes(got["f"]))))
	_case(rows, "同名替换（报价后换成同名另一件）", "MOD-208", "t_swap", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		var p: Array = got["picks"]
		var g := _new(got)
		var q := g.quote(got["node"], p, T.boxes(f), f.run.storage)
		f.run.storage.remove((p[1] as ItemInstance).uid)
		f.run.storage.admit(ItemInstance.create(f.items.get_def(T.IDS[1])))
		return _r(g.confirm(got["node"], q["ticket"], "s")))
	_case(rows, "移走一件（报价后）", "MOD-208", "t_move", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		var p: Array = got["picks"]
		var g := _new(got)
		var q := g.quote(got["node"], p, T.boxes(f), f.run.storage)
		f.run.storage.remove((p[2] as ItemInstance).uid)
		return _r(g.confirm(got["node"], q["ticket"], "m")))
	_case(rows, "产物未能接收（地上满）", "MOD-208", "t_room", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		var p: Array = got["picks"]
		var box := GridInventory.new(Vector2i(6, 6), 0, false)
		for x in p:
			f.run.storage.remove((x as ItemInstance).uid)
			box.try_add(x)
		var cap0 := f.run.storage.capacity
		var filler := ItemInstance.create(f.items.get_def(T.IDS[0]))
		f.run.storage.admit(filler)
		f.run.storage.capacity = 1
		var a := String(_new(got).quote(got["node"], p, [box, box, box], f.run.storage)["why"])
		f.run.storage.capacity = cap0
		f.run.storage.remove(filler.uid)
		for x in p:
			box.remove((x as ItemInstance).uid)
			f.run.storage.admit(x)
		return a)
	_case(rows, "存档失败 · 拿掉阻碍重试", "MOD-208", "t_fail", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		var g := _new(got)
		var q := g.quote(got["node"], got["picks"], T.boxes(f), f.run.storage)
		var held := T.block(f)
		var a := _r(g.confirm(got["node"], q["ticket"], "w"))
		DirAccess.remove_absolute(held)
		return a + " / " + _r(g.confirm(got["node"], q["ticket"], "w")))
	_case(rows, "存档失败", "原入口", "t_fail_o", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		var p: Array = got["picks"]
		var held := T.block(f)
		var a := _r(f.forge_token(got["node"], p[0], p[1], p[2], T.boxes(f)))
		DirAccess.remove_absolute(held)
		return a)
	_case(rows, "停铸牌（run.forge_token = false）", "MOD-208", "t_off", func(got: Dictionary) -> String:
		var f: GameFlow = got["f"]
		f.module_switches = {String(Q.KEY): false}
		var a := String(_new(got).look(got["node"])["why"])
		f.module_switches = {}
		return a)
	rows.append("")
	rows.append(_trail())
	ItemInstance._next_uid = save_uid
	return "\n".join(rows)


## 一次真实铸造的回执：三件来源、成品继承值、节点标记、保存时点（盘上局档在铸之后读）
static func _trail() -> String:
	var got := T.rest_flow("t_trail")
	if got.is_empty():
		return "没有休息点"
	var f: GameFlow = got["f"]
	var g: Mod208ForgeToken = Q.new(f)
	var q := g.quote(got["node"], got["picks"], T.boxes(f), f.run.storage)
	var r := g.confirm(got["node"], q["ticket"], "t")
	var out: Array[String] = ["| 项 | 值 |", "|---|---|"]
	for s in r["sources"]:
		out.append("| 来源 · %s | %s（%s，basis %d） |" % [s["slot"], s["def"], s["from"], int(s["basis"])])
	out.append("| 成品 | %s · 价值 %d · basis %d · 落点 %s |" % [r["token"]["def"], int(r["token"]["value"]), int(r["token"]["basis"]), r["landed"]])
	out.append("| 附魔 | %s |" % JSON.stringify(r["token"]["ench"], "", true))
	out.append("| 节点标记 | used_forge = %s · 点灰 = %s |" % [NodeEvents.forge_used(got["node"]), (got["node"] as MapNode).is_visited()])
	out.append("| 保存时点 | 牌落进地上、熄炉之后写一次；盘上：%s |" % _disk(f, (got["node"] as MapNode).id, T.uids_of(got["picks"])))
	S.cleanup(T.PREFIX + "t_trail")
	return "\n".join(out)
