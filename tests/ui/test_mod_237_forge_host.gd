extends RefCounted
## MOD-237：休息点铸炉屏接 MOD-208。槽里只放原件的引用（原件不离开棋盘 / 地上），铸成那一刻扣料、成品落位、熄炉、写局档一次提交。
## 种子同检验线（NodeScreens._seed_with 找出生点旁的休息点），knife / antler / cleaver 继承值 10 / 11 / 12，成品继承值 33。

const NodeScreens := preload("res://tests/ui/test_node_screens.gd")
const S := preload("res://tests/run/flow_support.gd")
const W := preload("res://tests/run/test_mod_208_forge_token.gd")
const GAME := "res://ui/game/game.tscn"
const PREFIX := "mod237_"
const IDS: Array[StringName] = [&"knife", &"antler", &"cleaver"]


## 开游戏场景、走上休息点、开铸炉，地上放三件（继承值 10 / 11 / 12）并存档。返回 {game, f, screen, node, uids}
static func _open(root: Window, tag: String) -> Dictionary:
	var c = NodeScreens._content()
	var kit: LoadoutDef = NodeScreens._kit(c)
	var a: Dictionary = NodeScreens._seed_with(c, &"rest", kit.items)
	if a.is_empty():
		return {}
	S.cleanup(PREFIX + tag)
	var game = (load(GAME) as PackedScene).instantiate()
	var p := S.paths(PREFIX + tag)
	game.save_path = String(p["run"])
	game.meta_path = String(p["meta"])
	game.settings_path = String(p["settings"])
	root.add_child(game)
	var f: GameFlow = game.flow
	f.chapters = [c.chapter] as Array[ChapterDef]
	var r := f.begin(c.chapter, kit, int(a["seed"]))
	f.pick_spawn(int(a["entry"]))
	var node := r.map.get_node(int(a["next"]))
	if not (f.step_to(node.id) and f.open_forge(node)):
		game.queue_free()
		return {}
	var screen = game.overlay()
	var uids: Array = []
	for id in IDS:
		var it := ItemInstance.create(f.items.get_def(id))
		it.set_basis(10 + uids.size())
		r.storage.admit(it)
		uids.append(it.uid)
	f.save()
	return {"game": game, "f": f, "screen": screen, "node": node, "uids": uids, "c": c, "tag": tag, "seed": a}


## 全新 GameFlow 读这一份自动档（不再存）：三件在不在、炉熄没熄、铸牌（号、继承值）
static func _reload(d: Dictionary) -> Dictionary:
	var c = d["c"]
	var g := S.flow(c, PREFIX + String(d["tag"]), 10000.0, null, true)
	if not g.continue_run():
		return {"ok": false}
	var r := g.run
	var tokens: Array = []
	for box in [r.board, r.storage]:
		for it in (box as ItemContainer).items():
			if Forge.is_token(it):
				tokens.append([(it as ItemInstance).uid, (it as ItemInstance).basis()])
	var out := {"ok": true, "material": (d["uids"] as Array).map(func(u): return r.holder_of(int(u)) != null),
		"used": NodeEvents.forge_used(r.map.get_node((d["node"] as MapNode).id)), "tokens": tokens}
	r.dispose()
	return out


static func _close(d: Dictionary) -> void:
	(d["game"] as Node).queue_free()
	S.cleanup(PREFIX + String(d["tag"]))


static func frame_three_saves(t: TestCase, root: Window) -> void:
	t.begin("MOD-237 · 铸后未取 / 手取后 / 直接回图：不另存，全新 GameFlow 读自动档两轮，都只有一枚继承值 33 的同号铸牌、三件已扣、炉已熄")
	for mode: String in ["left", "taken", "back"]:
		var d := _open(root, mode)
		if d.is_empty():
			t.uncovered("出生点旁没有休息点")
			return
		var f: GameFlow = d["f"]
		var screen = d["screen"]
		var uids: Array = d["uids"]
		for i in 3:
			t.check(screen.put_in(i, int(uids[i])), "%s：选进槽 %d" % [mode, i])
		t.eq((uids as Array).map(func(u): return f.run.holder_of(int(u)) == f.run.storage), [true, true, true], "%s：选料只引用，原件还在地上" % mode)
		t.check(screen.slot(0).items()[0].has_meta(screen.REF), "%s：槽里是引用" % mode)
		var tok: ItemInstance = screen.forge()
		t.not_null(tok, "%s：铸成" % mode)
		if tok == null:
			_close(d)
			continue
		t.eq(tok.basis(), 33, "%s：继承值 33" % mode)
		t.check(f.run.holder_of(tok.uid) != null, "%s：成品已在棋盘或地上" % mode)
		t.eq(screen.output().item_count(), 1, "%s：出牌槽显示这一枚" % mode)
		if mode == "taken":
			t.check(screen.take_token(), "手取")
			t.eq(screen.output().item_count(), 0, "手取后出牌槽空")
		elif mode == "back":
			t.check(screen.to_map(), "直接回图")
		var count := 0
		for box in [f.run.board, f.run.storage]:
			for it in (box as ItemContainer).items():
				count += 1 if Forge.is_token(it) else 0
		t.eq(count, 1, "%s：内存里只有一枚（取走 / 回图不再发）" % mode)
		for turn in 2:
			var r := _reload(d)
			t.check(bool(r["ok"]), "%s 第 %d 轮读档" % [mode, turn + 1])
			if bool(r["ok"]):
				t.eq(r["tokens"], [[tok.uid, 33]], "%s 第 %d 轮：唯一成品 %d / 33" % [mode, turn + 1, tok.uid])
				t.eq(r["material"], [false, false, false], "%s 第 %d 轮：三件已扣" % [mode, turn + 1])
				t.check(bool(r["used"]), "%s 第 %d 轮：炉已熄" % [mode, turn + 1])
		_close(d)


static func frame_refusals(t: TestCase, root: Window) -> void:
	t.begin("MOD-237 · 写失败退回可重试、关铸牌、原件挪走、同号不能两槽、取消、连续确认、拖进来的原件送回原处")
	var d := _open(root, "refuse")
	if d.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = d["f"]
	var screen = d["screen"]
	var uids: Array = d["uids"]
	var node: MapNode = d["node"]
	# 拖进来（模拟：记下原处后真把原件挪进槽）→ 原件送回原处、槽里换成引用
	var at0: int = (f.run.storage as ItemStash).index_of(int(uids[0]))
	screen._note_home(int(uids[0]))
	t.check(InventoryService.transfer_auto(f.run.storage, int(uids[0]), screen.slot(0)), "原件被拖进槽 0")
	t.eq(f.run.holder_of(int(uids[0])), f.run.storage, "原件送回地上")
	t.eq((f.run.storage as ItemStash).index_of(int(uids[0])), at0, "回到原序位")
	t.check(screen.slot(0).item_count() == 1 and screen.slot(0).items()[0].has_meta(screen.REF), "槽 0 是引用")
	t.check(not screen.put_in(1, int(uids[0])), "同一件不能再进第二个槽")
	t.check(screen.put_in(1, int(uids[1])) and screen.put_in(2, int(uids[2])), "放满")
	# 取消一槽再放回
	t.check(screen.take_back(2, int(uids[2])), "取回槽 2（只撤引用）")
	t.eq(f.run.holder_of(int(uids[2])), f.run.storage, "原件没动")
	t.check(screen.put_in(2, int(uids[2])), "再放回")
	# 关铸牌
	f.module_switches = {String(Mod208ForgeToken.KEY): false}
	t.eq(screen.forge(), null, "关铸牌：不铸")
	t.eq(String(f.last_forge["why"]), Mod208ForgeToken.OFF, "原因 off")
	f.module_switches = {}
	# 写失败：全部退回，可重试
	var disk := FileAccess.get_md5(f.save_path)
	var held := W.block(f)
	t.eq(screen.forge(), null, "写失败：不铸")
	t.eq(String(f.last_forge["why"]), Mod208ForgeToken.WRITE_FAILED, "原因 write_failed")
	t.eq(screen._forge_why(String(f.last_forge["why"])), UiText.t("forge.write_failed"), "提示可再铸（上一句关铸牌的告示还排在前面，这里核文案）")
	t.eq((uids as Array).map(func(u): return f.run.holder_of(int(u)) == f.run.storage), [true, true, true], "三件都在原处")
	t.check(not NodeEvents.forge_used(node), "炉没熄")
	t.eq(FileAccess.get_md5(f.save_path), disk, "盘上局档原样")
	t.eq(screen.picked().size(), 3, "三槽引用还在，可直接重试")
	DirAccess.remove_absolute(held)
	var tok: ItemInstance = screen.forge()
	t.not_null(tok, "拿掉阻碍：重试铸成")
	t.eq(screen.forge(), null, "连续确认：第二次不铸（炉熄了）")
	var count := 0
	for box in [f.run.board, f.run.storage]:
		for it in (box as ItemContainer).items():
			count += 1 if Forge.is_token(it) else 0
	t.eq(count, 1, "只有一枚")
	_close(d)


static func frame_stale(t: TestCase, root: Window) -> void:
	t.begin("MOD-237 · 选好后原件被挪走（换容器）：铸时拒绝、提示重新放、那一槽撤掉，什么都不扣")
	var d := _open(root, "stale")
	if d.is_empty():
		t.uncovered("出生点旁没有休息点")
		return
	var f: GameFlow = d["f"]
	var screen = d["screen"]
	var uids: Array = d["uids"]
	for i in 3:
		screen.put_in(i, int(uids[i]))
	t.check(InventoryService.transfer_auto(f.run.storage, int(uids[1]), f.run.board), "原件 1 挪上棋盘")
	t.eq(screen.forge(), null, "不铸")
	t.check(screen.notice_layer().current_text().contains(UiText.t("forge.stale")), "提示重新放")
	t.eq(screen.slot(1).item_count(), 0, "槽 1 撤掉")
	t.eq((uids as Array).map(func(u): return f.run.holder_of(int(u)) != null), [true, true, true], "三件都在")
	t.check(not NodeEvents.forge_used(d["node"]), "炉没熄")
	_close(d)
