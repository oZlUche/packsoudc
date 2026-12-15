## QA-Forge-Output（修复线）：熔铸扣料、熄炉、铸牌一次写盘。出牌槽只在铸炉屏里、不进档 ——
## 铸牌先落在本局地上再存档，屏幕再挪进出牌槽。中断重开、取牌后没存就退、正常返回、背包满、写盘失败、连续读档：
## 材料和铸牌不重不漏，炉状态一致。
extends RefCounted

const T175 := preload("res://tests/run/test_forge_175.gd")
const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "qa_forge_out"
const BLOCK := "user://qa_forge_out_block"


## 开一局、走上休息点、开铸炉屏、三件放进三槽。返回 {game, flow, node_id, screen, uids}（没开成空）
static func _open(t: TestCase, root: Window, c, kit: LoadoutDef) -> Dictionary:
	Support.cleanup(PREFIX)
	var game = (load(T175.GAME) as PackedScene).instantiate()
	game.save_path = String(Support.paths(PREFIX)["run"])
	game.meta_path = String(Support.paths(PREFIX)["meta"])
	game.settings_path = String(Support.paths(PREFIX)["settings"])
	root.add_child(game)
	var flow: GameFlow = game.flow
	flow.chapters = [c.chapter] as Array[ChapterDef]
	flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	var node := T175._rest_next_to_spawn(flow, c, kit)
	if node == null or not flow.step_to(node.id) or not flow.open_forge(node):
		t.check(false, "走上休息点、开铸炉")
		_close(game)
		return {}
	var screen = game.overlay()
	var uids: Array[int] = []
	for id in [&"knife", &"antler", &"cleaver"]:
		var inst := T175._inst(c.items, id)
		flow.run.storage.admit(inst)
		uids.append(inst.uid)
	for i in 3:
		screen.put_in(i, uids[i])
	return {"game": game, "flow": flow, "node_id": node.id, "screen": screen, "uids": uids}


static func _close(game: Node) -> void:
	if game.get_parent() != null:
		game.get_parent().remove_child(game)
	game.free()


## 「进程退出、重开继续」：丢掉这个游戏节点，用同一份档新建流程读回
static func _restart(c, game: Node) -> GameFlow:
	_close(game)
	var g := Support.flow(c, PREFIX, 10000.0, null, true)
	return g if g.continue_run() else null


## 这一局里铸牌有几枚（棋盘 + 地上按定义数），材料还剩几件（按编号找）
static func _count(run: RunState, uids: Array) -> Array:
	var tokens := 0
	for raw in run.board.items() + run.storage.items():
		tokens += 1 if Forge.is_token(raw as ItemInstance) else 0
	var left := 0
	for uid in uids:
		left += 1 if run.holder_of(int(uid)) != null else 0
	return [tokens, left]


static func frame_interrupt(t: TestCase, root: Window) -> void:
	t.begin("QA-Forge-Output：铸出后不取、不返回就退出 → 重开：铸牌一枚在地上、三件已扣、炉已熄；连读两次不变")
	var c = NodeScreens._content()
	var o := _open(t, root, c, NodeScreens._kit(c))
	if o.is_empty():
		return
	var before: Array = _count((o["flow"] as GameFlow).run, [])
	var tok: ItemInstance = o["screen"].forge()
	t.not_null(tok, "铸成")
	t.eq(o["screen"].output().item_count(), 1, "出牌槽一枚")
	var g := _restart(c, o["game"])
	t.not_null(g, "重开继续")
	if g == null:
		Support.cleanup(PREFIX)
		return
	t.eq(_count(g.run, o["uids"]), [int(before[0]) + 1, 0], "铸牌一枚、三件都扣了")
	t.check(tok != null and g.run.storage.has_item(tok.uid), "那一枚在地上")
	t.check(NodeEvents.forge_used(g.run.map.get_node(int(o["node_id"]))), "炉已熄")
	var h := Support.flow(c, PREFIX, 10000.0, null, true)
	t.check(h.continue_run(), "再读一次")
	t.eq(_count(h.run, o["uids"]), [int(before[0]) + 1, 0], "连读：还是一枚、三件都扣")
	t.check(not h.open_forge(h.run.map.get_node(int(o["node_id"]))), "熄了的炉开不了，不能再铸")
	Support.cleanup(PREFIX)


static func frame_take_then_quit(t: TestCase, root: Window) -> void:
	t.begin("QA-Forge-Output：取进背包后没存就退出 → 重开回到存档那一刻：一枚在地上，没有第二枚")
	var c = NodeScreens._content()
	var o := _open(t, root, c, NodeScreens._kit(c))
	if o.is_empty():
		return
	var before: Array = _count((o["flow"] as GameFlow).run, [])
	var tok: ItemInstance = o["screen"].forge()
	t.check(o["screen"].take_token(), "从出牌槽取进背包")
	t.check(tok != null and not (o["flow"] as GameFlow).run.storage.has_item(tok.uid) and (o["flow"] as GameFlow).run.holder_of(tok.uid) != null, "取走：只在背包里一处")
	var g := _restart(c, o["game"])
	t.not_null(g, "重开继续")
	if g != null:
		t.eq(_count(g.run, o["uids"]), [int(before[0]) + 1, 0], "一枚、三件都扣")
	Support.cleanup(PREFIX)


static func frame_return(t: TestCase, root: Window) -> void:
	t.begin("QA-Forge-Output：铸出后直接返回（不手取）→ 铸牌回背包；重读一枚、三件已扣、炉熄")
	var c = NodeScreens._content()
	var o := _open(t, root, c, NodeScreens._kit(c))
	if o.is_empty():
		return
	var flow: GameFlow = o["flow"]
	var before: Array = _count(flow.run, [])
	var tok: ItemInstance = o["screen"].forge()
	t.check(o["screen"].to_map(), "返回")
	t.check(tok != null and flow.run.holder_of(tok.uid) != null, "铸牌回了背包（棋盘或地上）")
	flow.save()
	var g := _restart(c, o["game"])
	t.not_null(g, "重读")
	if g != null:
		t.eq(_count(g.run, o["uids"]), [int(before[0]) + 1, 0], "一枚、三件都扣")
		t.check(tok != null and g.run.holder_of(tok.uid) != null, "还是那一枚")
		t.check(NodeEvents.forge_used(g.run.map.get_node(int(o["node_id"]))), "炉熄")
	Support.cleanup(PREFIX)


static func frame_full_bag(t: TestCase, root: Window) -> void:
	t.begin("QA-Forge-Output：背包塞满时返回 → 铸牌落在地上；重读一枚")
	var c = NodeScreens._content()
	var o := _open(t, root, c, NodeScreens._kit(c))
	if o.is_empty():
		return
	var flow: GameFlow = o["flow"]
	var before: Array = _count(flow.run, [])
	var tok: ItemInstance = o["screen"].forge()
	var filler := 0
	for _i in 200:
		if not flow.run.board.try_add(T175._inst(c.items, &"knife"), true):
			break
		filler += 1
	t.check(filler > 0, "把背包塞满（%d 件）" % filler)
	t.check(o["screen"].to_map(), "返回")
	t.check(tok != null and flow.run.storage.has_item(tok.uid), "放不下：铸牌落在地上")
	flow.save()
	var g := _restart(c, o["game"])
	t.not_null(g, "重读")
	if g != null:
		t.eq(_count(g.run, o["uids"]), [int(before[0]) + 1, 0], "一枚、三件都扣")
	Support.cleanup(PREFIX)


static func frame_write_fail(t: TestCase, root: Window) -> void:
	t.begin("QA-Forge-Output：写盘失败 → 整笔撤回：材料回槽、炉没熄、没有铸牌；修好后照常铸一枚")
	var c = NodeScreens._content()
	var o := _open(t, root, c, NodeScreens._kit(c))
	if o.is_empty():
		return
	var flow: GameFlow = o["flow"]
	var screen = o["screen"]
	var good := flow.save_path
	var f := FileAccess.open(BLOCK, FileAccess.WRITE)     # 拿一个文件当目录：写不进去
	f.store_string("x")
	f.close()
	flow.save_path = BLOCK + "/run.json"
	var before: Array = _count(flow.run, [])
	t.eq(screen.forge(), null, "写不进去：没铸成")
	for i in 3:
		t.check(screen.slot(i).has_item(int(o["uids"][i])), "槽 %d 的材料原样在" % i)
	t.check(not NodeEvents.forge_used(flow.run.map.get_node(int(o["node_id"]))), "炉没熄")
	t.eq([screen.output().item_count(), _count(flow.run, [])[0]], [0, before[0]], "出牌槽空、局里没有多一枚")
	flow.save_path = good
	DirAccess.remove_absolute(ProjectSettings.globalize_path(BLOCK))
	var tok: ItemInstance = screen.forge()
	t.not_null(tok, "修好后照常铸")
	var g := _restart(c, o["game"])
	t.not_null(g, "重开")
	if g != null:
		t.eq(_count(g.run, o["uids"]), [int(before[0]) + 1, 0], "只一枚、三件都扣")
	Support.cleanup(PREFIX)
