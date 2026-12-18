## MOD-208：休息点铸牌的选料与成品交接（真 GameFlow，出生点旁就是休息点；隔离局档）。
extends RefCounted

const Q := preload("res://core/run/mod_208/mod208_forge_token.gd")
const S := preload("res://tests/run/flow_support.gd")
const F175 := preload("res://tests/run/test_forge_175.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const PREFIX := "mod208_"
const IDS: Array[StringName] = [&"knife", &"antler", &"cleaver"]


## 开一局走上休息点、写过局外与局档。返回 {f, node, picks}；找不到休息点返回空
static func rest_flow(tag: String) -> Dictionary:
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var f := S.flow(c, PREFIX + tag)
	var node := F175._rest_next_to_spawn(f, c, kit)
	if node == null or not f.step_to(node.id):
		return {}
	var guard := 0
	while f.screen == GameFlow.Screen.EVENT and guard < 5 and f.run.current_node() != node:
		guard += 1
		f.choose_event(0)
	MetaSave.write(f.meta, f.meta_path)
	var picks: Array = []
	for id in IDS:
		var inst := ItemInstance.create(f.items.get_def(id))
		f.run.storage.admit(inst)
		picks.append(inst)
	f.save()
	return {"f": f, "node": node, "picks": picks}


static func boxes(f: GameFlow) -> Array:
	return [f.run.storage, f.run.storage, f.run.storage]


## 一局里（棋盘 + 地上）某定义有几件
static func count(f: GameFlow, id: StringName) -> int:
	var n := 0
	for c in [f.run.board, f.run.storage]:
		for v in (c as ItemContainer).items():
			if (v as ItemInstance).def.id == id:
				n += 1
	return n


static func held(f: GameFlow, uids: Array) -> Array:
	return uids.map(func(u): return f.run.holder_of(int(u)) != null)


static func uids_of(picks: Array) -> Array:
	return picks.map(func(p): return (p as ItemInstance).uid)


static func _norm(d: Dictionary) -> String:
	return JSON.stringify(JSON.parse_string(JSON.stringify(d)), "", true)


static func block(f: GameFlow) -> String:
	var held_dir := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.save_path))
	DirAccess.make_dir_recursive_absolute(held_dir)
	return held_dir


static func run_real(t: TestCase) -> void:
	t.begin("MOD-208 · 真实可铸：三件拿走、铸牌落进地上、熄炉、写了局档；同一请求号重放不再铸；两轮存读不吞料不复制")
	var got := rest_flow("real")
	if got.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = got["f"]
	var node: MapNode = got["node"]
	var picks: Array = got["picks"]
	var g: Mod208ForgeToken = Q.new(f)
	t.eq(g.look(node), {"open": true, "why": ""}, "能铸")
	var q := g.quote(node, picks, boxes(f), f.run.storage)
	t.check(bool(q["ok"]), "选料过了")
	t.eq(q["ench"], Forge.forge(picks[0].def, picks[1].def, picks[2].def), "报价上的附魔 = 原表算法")
	t.check(not NodeEvents.forge_used(node), "选料不熄炉")
	var tokens0 := count(f, Forge.TOKEN_ID)
	var r := g.confirm(node, q["ticket"], "r1")
	t.check(bool(r["ok"]), "铸成")
	t.eq(held(f, uids_of(picks)), [false, false, false], "三件都拿走了")
	t.eq(count(f, Forge.TOKEN_ID), tokens0 + 1, "多一枚铸牌")
	t.check(f.run.storage.has_item(int(r["token_uid"])), "铸牌真的在地上（不是只交回）")
	t.eq(r["landed"], "storage", "回执记落点")
	t.eq((r["sources"] as Array).map(func(s): return [s["slot"], s["def"], s["from"]]),
		[["timing", "knife", "storage"], ["effect", "antler", "storage"], ["value", "cleaver", "storage"]], "回执记三件来源")
	t.eq(r["token"]["value"], Forge.TOKEN_VALUE, "成品价值固定")
	t.check(NodeEvents.forge_used(node), "熄炉")
	t.check(not node.is_visited(), "休息点没灰（休息、神坛两份不受影响）")
	var r2 := g.confirm(node, q["ticket"], "r1")
	t.eq([r2["ok"], r2["replayed"], r2["token_uid"]], [true, true, r["token_uid"]], "同一请求号：重放原回执")
	t.eq(count(f, Forge.TOKEN_ID), tokens0 + 1, "重放不多铸")
	t.eq(g.confirm(node, q["ticket"], "r2")["why"], Q.USED, "换请求号：熄了")
	var ench: Dictionary = r["token"]["ench"]
	for round_ in 2:
		t.check(f.continue_run(), "第 %d 轮读档" % (round_ + 1))
		var here := f.run.map.get_node(node.id)
		t.check(NodeEvents.forge_used(here), "第 %d 轮：炉还是熄的" % (round_ + 1))
		t.eq(count(f, Forge.TOKEN_ID), tokens0 + 1, "第 %d 轮：铸牌一枚" % (round_ + 1))
		var tok := f.run.storage.get_item(int(r["token_uid"]))
		t.check(tok != null and _norm(Forge.enchant_of(tok)) == _norm(ench), "第 %d 轮：同一枚、附魔原样（数字按存档读回的浮点比）" % (round_ + 1))
		t.eq(held(f, uids_of(picks)), [false, false, false], "第 %d 轮：三件没回来" % (round_ + 1))
		f.save()
	S.cleanup(PREFIX + "real")


static func run_refusals(t: TestCase) -> void:
	t.begin("MOD-208 · 选料拒绝：错槽、重复编号、铸牌当料、上锁、不在脚下、不是休息点、去处不进档；拒了一件不动")
	var got := rest_flow("refuse")
	if got.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = got["f"]
	var node: MapNode = got["node"]
	var picks: Array = got["picks"]
	var g: Mod208ForgeToken = Q.new(f)
	var side := GridInventory.new(Vector2i(2, 2), 0, false)
	var moved := f.run.storage.remove((picks[1] as ItemInstance).uid)
	side.try_add(moved)
	var wrong := g.quote(node, picks, [f.run.storage, f.run.storage, side], f.run.storage)
	t.eq([wrong["why"], (wrong["slots"] as Array).map(func(s): return s["why"])], [Q.NOT_IN, ["", Q.NOT_IN, Q.NOT_IN]], "错槽：效果在旁边的格子、数值不在")
	t.check(bool(g.quote(node, picks, [f.run.storage, side, f.run.storage], f.run.storage)["ok"]), "原容器对上就行")
	side.remove(moved.uid)
	f.run.storage.admit(moved)
	var dup := g.quote(node, [picks[0], picks[0], picks[2]], boxes(f), f.run.storage)
	t.eq((dup["slots"] as Array).map(func(s): return s["why"]), [Q.SAME_UID, Q.SAME_UID, ""], "重复编号")
	t.eq(g.quote(node, [picks[0], null, picks[2]], boxes(f), f.run.storage)["why"], Q.EMPTY, "空槽")
	var tok := ItemInstance.create(f.items.get_def(Forge.TOKEN_ID))
	f.run.storage.admit(tok)
	t.eq(g.quote(node, [tok, picks[1], picks[2]], boxes(f), f.run.storage)["why"], Q.IS_TOKEN, "铸牌不当料")
	f.run.storage.remove(tok.uid)
	(picks[2] as ItemInstance).state[ItemInstance.LOCKED_KEY] = true
	var locked_why: String = g.quote(node, picks, boxes(f), f.run.storage)["why"]
	(picks[2] as ItemInstance).state.erase(ItemInstance.LOCKED_KEY)
	t.eq(locked_why, Q.LOCKED, "上锁的不进铸炉")
	t.eq(g.quote(node, picks, boxes(f), side)["why"], Q.BAD_TARGET, "去处不是这一局的棋盘或地上")
	var other := f.run.map.get_node(f.run.map.entry_ids[0])
	t.eq(g.look(other)["why"], Q.NOT_HERE, "不在脚下")
	f.module_switches = {String(Q.KEY): false}
	t.eq(g.look(node)["why"], Q.OFF, "停铸牌")
	t.check(not NodeEvents.forge_used(node) and not node.is_visited(), "停铸牌：炉没动、点没灰")
	t.check(not NodeEvents.rest_part_used(node, &"rest") and not NodeEvents.rest_part_used(node, &"altar"), "停铸牌：休息、神坛两份照旧可用")
	f.module_switches = {}
	t.eq(held(f, uids_of(picks)), [true, true, true], "拒了：三件都还在")
	t.check(not NodeEvents.forge_used(node), "拒了：炉没熄")
	# 原入口对照：容器里没有那件照样铸出（料没扣、牌多一枚），同一件当三件也铸
	var before := count(f, Forge.TOKEN_ID)
	var orig := f.forge_token(node, picks[0], picks[0], picks[0], [side, side, side])
	t.check(orig == null, "MOD-237 接线后：宿主 forge_token 容器里没这件 / 同一件当三件都不铸")
	t.eq(held(f, uids_of(picks)), [true, true, true], "三件一件没少")
	t.eq(count(f, Forge.TOKEN_ID), before, "没多出铸牌")
	S.cleanup(PREFIX + "refuse")


static func run_swap_and_move(t: TestCase) -> void:
	t.begin("MOD-208 · 确认前重查：同名替换、移走一件、点变了 → 拒，三件与炉原样")
	var got := rest_flow("swap")
	if got.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = got["f"]
	var node: MapNode = got["node"]
	var picks: Array = got["picks"]
	var g: Mod208ForgeToken = Q.new(f)
	var q := g.quote(node, picks, boxes(f), f.run.storage)
	var twin := ItemInstance.create(f.items.get_def(IDS[1]))
	f.run.storage.remove((picks[1] as ItemInstance).uid)
	f.run.storage.admit(twin)
	t.eq(g.confirm(node, q["ticket"], "a")["why"], Q.NOT_IN, "同名替换：报价上那一件不在了")
	f.run.storage.remove(twin.uid)
	f.run.storage.admit(picks[1])
	var q2 := g.quote(node, picks, boxes(f), f.run.storage)
	var gone := f.run.storage.remove((picks[2] as ItemInstance).uid)
	t.eq(g.confirm(node, q2["ticket"], "b")["why"], Q.NOT_IN, "移走一件")
	f.run.storage.admit(gone)
	var q3 := g.quote(node, picks, boxes(f), f.run.storage)
	var bad: Dictionary = (q3["ticket"] as Dictionary).duplicate()
	bad["ver"] = "x"
	t.eq(g.confirm(node, bad, "c")["why"], Q.STALE, "报价对不上")
	t.eq(held(f, uids_of(picks)), [true, true, true], "三件都在")
	t.check(not NodeEvents.forge_used(node), "炉没熄")
	t.check(bool(g.confirm(node, q3["ticket"], "c")["ok"]), "拒过的请求号可以再试")
	S.cleanup(PREFIX + "swap")


static func run_no_room(t: TestCase) -> void:
	t.begin("MOD-208 · 产物未能接收：副本试算放不下 → 选料就拒、一件不动；三件就在去处时让出的位置算数")
	var got := rest_flow("room")
	if got.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = got["f"]
	var node: MapNode = got["node"]
	var picks: Array = got["picks"]
	var g: Mod208ForgeToken = Q.new(f)
	var side := GridInventory.new(Vector2i(6, 6), 0, false)
	for p in picks:
		f.run.storage.remove((p as ItemInstance).uid)
		side.try_add(p)
	var cap0 := f.run.storage.capacity
	var filler := ItemInstance.create(f.items.get_def(IDS[0]))
	f.run.storage.admit(filler)
	f.run.storage.capacity = f.run.storage.item_count()
	var uid0 := ItemInstance._next_uid
	var q := g.quote(node, picks, [side, side, side], f.run.storage)
	t.eq(q["why"], Q.NO_ROOM, "地上满了")
	t.eq(ItemInstance._next_uid, uid0, "试算不耗物品编号")
	t.eq(side.item_count(), 3, "三件原样")
	f.run.storage.remove(filler.uid)
	f.run.storage.capacity = cap0
	for p in picks:
		side.remove((p as ItemInstance).uid)
		f.run.storage.admit(p)
	f.run.storage.capacity = f.run.storage.item_count()
	t.eq(g.quote(node, picks, boxes(f), f.run.storage)["why"], "", "三件就在地上：拿走后让出位置，放得下")
	f.run.storage.capacity = cap0
	S.cleanup(PREFIX + "room")


static func run_write_fail(t: TestCase) -> void:
	t.begin("MOD-208 · 存档失败：全部退回（三件回原位、牌拿走、炉没熄），盘上局档原样；拿掉阻碍可重试")
	var got := rest_flow("fail")
	if got.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = got["f"]
	var node: MapNode = got["node"]
	var picks: Array = got["picks"]
	var g: Mod208ForgeToken = Q.new(f)
	var order := f.run.storage.items().map(func(v): return (v as ItemInstance).uid)
	var tokens0 := count(f, Forge.TOKEN_ID)
	var last := FileAccess.get_file_as_string(f.save_path)
	var q := g.quote(node, picks, boxes(f), f.run.storage)
	var held_dir := block(f)
	var r := g.confirm(node, q["ticket"], "w")
	t.eq(r["why"], Q.WRITE_FAILED, "写不成")
	t.eq(f.run.storage.items().map(func(v): return (v as ItemInstance).uid), order, "地上原样（顺序也一样）")
	t.eq(count(f, Forge.TOKEN_ID), tokens0, "牌拿走了")
	t.check(not NodeEvents.forge_used(node), "炉没熄")
	t.eq(FileAccess.get_file_as_string(f.save_path), last, "盘上局档原样")
	DirAccess.remove_absolute(held_dir)
	var r2 := g.confirm(node, q["ticket"], "w")
	t.check(bool(r2["ok"]) and not bool(r2["replayed"]), "拿掉阻碍：同一请求号重试成了")
	# 原入口对照：写不成也照样熄炉、扣料、交回铸牌
	var got2 := rest_flow("fail_orig")
	var f2: GameFlow = got2["f"]
	var p2: Array = got2["picks"]
	var h2 := block(f2)
	var tok := f2.forge_token(got2["node"], p2[0], p2[1], p2[2], boxes(f2))
	t.check(tok == null and not NodeEvents.forge_used(got2["node"]), "MOD-237 接线后：宿主写不成就不铸、炉不熄")
	t.eq(held(f2, uids_of(p2)), [true, true, true], "三件都退回")
	DirAccess.remove_absolute(h2)
	S.cleanup(PREFIX + "fail")
	S.cleanup(PREFIX + "fail_orig")
