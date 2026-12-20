## MOD-639：悬停的路线不变时，背包里拿走、放进、调位置、取消拖动之后，地图浮窗的行动预告跟不跟着变。
## 纯算：按现在背包重算的副本（没有合格道具 / 都差两层以上 / 有一件差一层 / 全差一层）、只读。
## 真实游戏屏（自由模式、进阶九、种子 7、出生点 1，【直接置位】的布置见工具）：真实鼠标悬停 → B 开包 → 双击放地上 → B 收包 →
## 不动 / 同点挪 / 移出移回；拖到别处与地上双击进包要系统鼠标，在 xvfb 下由工具 tools/mod_639_hover_table.gd 跑。
extends RefCounted

const Run := preload("res://tools/mod_639_hover_run.gd")


static func _item(run: RunState, items: Object, layers: int) -> ItemInstance:
	var ids: Array = items.call("all_ids")
	ids.sort()
	for id in ids:
		var def: ItemDef = items.call("get_def", id)
		if def == null or def.is_bag:
			continue
		var inst := ItemInstance.create(def, 0)
		if not ItemErosion.eligible(inst):
			continue
		for y in run.board.size.y:
			for x in run.board.size.x:
				if run.board.can_place_def(def, Vector2i(x, y), 0):
					if run.board.place(inst, Vector2i(x, y), 0):
						for i in layers:
							ItemErosion.add(inst)
						return inst
	return null


static func frame_copy_kinds(t: TestCase, root: Window) -> void:
	var d = Run.open(root, "mod639_t_kinds", "zh", true)
	t.check(d.run != null and d.target >= 0 and d.item_uid >= 0, "开出局、挑到目标点、放了一件合格道具")
	if not (d.run != null and d.target >= 0 and d.item_uid >= 0):
		d.close()
		return
	var path: Array[int] = d.map().call("preview_path", d.target)
	t.eq(path, [d.target] as Array[int], "目标是隔壁：预览这一步")
	var c := Mod639HoverCheck.copy(d.run, path)
	t.eq(int(c["raw"][ActionPreview.ITEM_LAYER]), 2, "原提示：一定侵蚀一件随身道具")
	t.eq(String(c["fact"]["kind"]), Mod639HoverCheck.BAG_LAYER, "一件、0 层 = 只加层")
	t.check(bool(c["same"]), "有一件还远：原提示与副本一致")
	var inst: ItemInstance = d.run.board.get_item(d.item_uid)
	ItemErosion.add(inst)
	ItemErosion.add(inst)
	c = Mod639HoverCheck.copy(d.run, path)
	t.eq(String(c["fact"]["kind"]), Mod639HoverCheck.BAG_SURE_BREAK, "唯一一件差一层 = 一定毁")
	t.eq(int(c["bag"][ActionPreview.ITEM_LOSS]), 2, "副本：一定毁掉一件")
	t.eq(int(c["raw"][ActionPreview.ITEM_LOSS]), 0, "原提示不说会毁")
	t.check(not bool(c["same"]), "原提示与副本不同")
	var other := _item(d.run, d.flow.items, 0)
	t.check(other != null, "再放一件 0 层")
	c = Mod639HoverCheck.copy(d.run, path)
	t.eq(String(c["fact"]["kind"]), Mod639HoverCheck.BAG_MAYBE_BREAK, "一件差一层一件还远 = 可能毁")
	t.eq(int(c["bag"][ActionPreview.ITEM_LOSS]), 1, "副本：可能毁")
	d.run.board.remove(d.item_uid)
	if other != null:
		d.run.board.remove(other.uid)
	c = Mod639HoverCheck.copy(d.run, path)
	t.eq(String(c["fact"]["kind"]), Mod639HoverCheck.BAG_NONE, "没有合格道具")
	t.eq(int(c["bag"][ActionPreview.ITEM_LAYER]), 0, "副本：不侵蚀")
	t.eq(int(c["raw"][ActionPreview.ITEM_LAYER]), 2, "原提示照样说一定侵蚀")
	t.eq(Mod639HoverCheck.diff(c), ["item_layer 2→0"] as Array[String], "差异只在道具那一项")
	var fp := Mod639HoverCheck.fingerprint(d.run)
	for i in 3:
		Mod639HoverCheck.copy(d.run, path)
	t.eq(Mod639HoverCheck.fingerprint(d.run), fp, "算三次副本：随机数、背包、时钟、侵蚀都不动")
	t.eq(Mod639HoverCheck.copy(d.run, [] as Array[int])["raw"], {}, "空路线不算")
	d.close()


static func frame_real_empty(t: TestCase, root: Window) -> void:
	for lang in ["zh", "en"]:
		var d = Run.open(root, "mod639_t_empty_" + lang, lang, true)
		if not (d.run != null and d.target >= 0 and d.item_uid >= 0):
			t.check(false, "开局 " + lang)
			d.close()
			continue
		var at: Vector2 = d.node_global(d.target)
		var fp0 := Mod639HoverCheck.fingerprint(d.run)
		d.move_to(at)
		var l: Dictionary = d.look()
		t.eq(int(l["hover"]), d.target, "%s 悬停命中目标点" % lang)
		t.check(bool(l["tip_on"]) and bool(l["tip_item"]), "%s 浮窗显示，带侵蚀道具那一项" % lang)
		t.eq(Mod639HoverCheck.fingerprint(d.run), fp0, "%s 悬停不动随机数和物品" % lang)
		d.key_b()
		l = d.look()
		t.check(bool(l["bag"]) and not bool(l["tip_on"]), "%s B 开包：浮窗收起" % lang)
		# 同一帧里背包窗还没排版，点不中格子：直接调双击接的那个处理（quick_move）；真实双击在工具（xvfb）里
		var pn: Object = d.panel()
		pn.call("quick_move", pn.get("board_view"), d.item_uid)
		t.check(d.run.board.get_item(d.item_uid) == null and d.run.storage.has_item(d.item_uid), "%s 【构造】双击处理：最后一件合格道具放到地上" % lang)
		l = d.look()
		t.eq(int(l["eligible"]), 0, "%s 背包里没有合格道具了" % lang)
		t.check(not bool(l["tip_on"]), "%s 包开着：没有旧浮窗穿透" % lang)
		var fp1 := Mod639HoverCheck.fingerprint(d.run)
		d.key_b()
		l = d.look()
		t.check(not bool(l["bag"]) and not bool(l["tip_on"]), "%s 收包、鼠标不动：浮窗不回来（不会挂着旧的）" % lang)
		t.eq(int(l["hover"]), d.target, "%s 鼠标没进过背包窗：悬停点还记着目标" % lang)
		d.move_to(at + Vector2(3, 0))
		l = d.look()
		t.check(int(l["hover"]) == d.target and not bool(l["tip_on"]),
			"%s 发现：同一点上挪 3 px 不重发悬停，浮窗不回来（要移出再移回）" % lang)
		d.move_to(d.empty_global())
		t.eq(int(d.look()["hover"]), -1, "%s 移出：不命中" % lang)
		d.move_to(at)
		l = d.look()
		t.check(int(l["hover"]) == d.target and bool(l["tip_on"]), "%s 移回：重新命中、浮窗显示" % lang)
		t.check(bool(l["tip_item"]) and int(l["raw_item"]) == 2 and int(l["bag_item"]) == 0,
			"%s 发现：背包已无合格道具，浮窗仍说进去侵蚀一件（原提示不看背包，副本为 0）" % lang)
		t.eq(Mod639HoverCheck.fingerprint(d.run), fp1, "%s 收包后看来看去：随机数、物品、时钟都不动" % lang)
		d.close()


static func frame_real_cancel(t: TestCase, root: Window) -> void:
	var d = Run.open(root, "mod639_t_cancel", "zh", true)
	if not (d.run != null and d.target >= 0 and d.item_uid >= 0):
		t.check(false, "开局")
		d.close()
		return
	var at: Vector2 = d.node_global(d.target)
	d.move_to(at)
	d.key_b()
	var p: Vector2 = d.board_item_global(d.item_uid)
	var origin: Vector2i = d.run.board.get_item(d.item_uid).origin
	d.move_to(p)
	d.press(p, true)
	d.move_to(p + Vector2(80, 40))
	d.press(p + Vector2(80, 40), true, MOUSE_BUTTON_RIGHT)
	d.press(p + Vector2(80, 40), false, MOUSE_BUTTON_RIGHT)
	d.press(p + Vector2(80, 40), false)
	var inst: ItemInstance = d.run.board.get_item(d.item_uid)
	t.check(inst != null and inst.origin == origin, "右键取消：那件回原位")
	d.key_b()
	d.move_to(d.empty_global())
	d.move_to(at)
	var l: Dictionary = d.look()
	t.check(int(l["hover"]) == d.target and bool(l["tip_on"]) and bool(l["same"]), "取消拖动后移出再移回：重新命中，原提示与副本一致")
	d.close()
