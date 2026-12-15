## P06-2A 界面：基地「仓库」页包架下面的【领取旧背包】（确认页写每档一只、只返还包体；取消不发；领过、已有就不露；
## 远征中压灰写原因），开局屏棋盘下的牺牲匣预告（空匣、装入、移空、双匣标 1、没有匣不露）。中英都看
extends RefCounted

const Warehouse := preload("res://tests/ui/test_base_warehouse_178.gd")
const CS := preload("res://tests/run/test_character_setup.gd")
const Support := preload("res://tests/run/flow_support.gd")
const BOX := &"sacrifice_box"
const OLD := &"travelers_old_pack"


static func _meta_screen(root: Window, p06: bool) -> Array:
	var f := Warehouse._flow()
	f.settings.p06_entrust = p06
	var screen = Warehouse._screen(f, root)
	screen.show_tab("warehouse")
	return [f, screen]


static func frame_rack_claim(t: TestCase, root: Window) -> void:
	t.begin("P06-2A · 包架【领取旧背包】：开关关着不露；能领时可按；确认页说明只返还包体；先不领什么都不发；领了上包架、键收起；远征中压灰写原因")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var off: Array = _meta_screen(root, false)
		var off_claim: OldPackClaim = off[1].old_pack_claim()
		t.check(off_claim != null and not off_claim.visible, "%s：试验开关关着，键不露" % lang)
		off[1].queue_free()
		Warehouse._cleanup()
		var got: Array = _meta_screen(root, true)
		var f: GameFlow = got[0]
		var screen = got[1]
		var claim: OldPackClaim = screen.old_pack_claim()
		t.check(claim.is_visible_in_tree() and not claim.key.disabled, "%s：能领，键在包架那一列、可按" % lang)
		t.eq(claim.key.text, UiText.t("old_pack.claim"), "%s：键上写领取旧背包" % lang)
		t.check(claim.key.get_minimum_size().x <= OldPackClaim.SIZE.x + 0.5, "%s：键字不撑宽（%.0f）" % [lang, claim.key.get_minimum_size().x])
		claim.key.pressed.emit()
		t.check(screen.old_pack_open(), "%s：按了先弹确认页" % lang)
		var body: Control = screen.find_child("OldPackBody", true, false)
		var name_ := Names.of(f.items.get_def(OLD))
		t.check(body != null and (body.get_child(0) as RichTextLabel).get_parsed_text().contains(name_), "%s：确认页写包名和只返还包体" % lang)
		t.eq(f.meta.rack.count_of(OLD), 0, "%s：确认前没发" % lang)
		(screen.find_child("OldPackNo", true, false) as Button).pressed.emit()
		t.check(not screen.old_pack_open() and f.meta.rack.count_of(OLD) == 0 and not f.meta.old_pack_claimed, "%s：先不领：关掉、没发、资格还在" % lang)
		screen.show_old_pack()
		(screen.find_child("OldPackYes", true, false) as Button).pressed.emit()
		t.check(f.meta.rack.count_of(OLD) == 1 and f.meta.old_pack_claimed, "%s：领了：包架上一只" % lang)
		t.check(not claim.visible, "%s：领过，键收起" % lang)
		t.check(screen._wh.rack_view() != null and f.meta.rack.kinds().has(OLD), "%s：包架列表里有它" % lang)
		screen.queue_free()
		Warehouse._cleanup()
		var busy: Array = _meta_screen(root, true)
		var fb: GameFlow = busy[0]
		fb.meta.departed_run = "run_busy"
		var bclaim: OldPackClaim = busy[1].old_pack_claim()
		bclaim.refresh()
		t.check(bclaim.visible and bclaim.key.disabled, "%s：远征没结束：键压灰" % lang)
		t.eq(bclaim.why_label.text, UiText.t("old_pack.why_in_run"), "%s：写原因" % lang)
		busy[1].show_old_pack()
		t.check(not busy[1].old_pack_open(), "%s：压灰时确认页也开不了" % lang)
		busy[1].queue_free()
		Warehouse._cleanup()
	UiText.lang = keep


## 开局屏（正式废墟），返回 [game, flow, setup]
static func _setup(root: Window) -> Array:
	Support.cleanup("char")
	var game = load(CS.GAME).instantiate()
	game.save_path = CS.SAVE
	game.meta_path = CS.META
	root.add_child(game)
	var flow: GameFlow = game.flow
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	for gi in setup._chapters.size():
		if setup._chapters[gi].id == &"free_mode":
			setup.choose_chapter(gi)
	return [game, flow, setup]


static func _small_def(flow: GameFlow) -> ItemDef:
	var ids: Array = flow.items.ids()
	ids.sort()
	for id in ids:
		var d: ItemDef = flow.items.get_def(id)
		if d != null and not d.is_bag and not d.is_commission() and MetaState.keeps(d) and d.shape != null and d.shape.cell_count() == 1:
			return d
	return null


static func _put_in(board: GridInventory, inst: ItemInstance, bag: ItemInstance) -> bool:
	for c in bag.absolute_cells(bag.def.shape.cells_rotated(bag.rotation)):
		if board.bag_at(c) == bag.uid and board.place(inst, c, 0):
			return true
	return false


static func frame_setup_box_note(t: TestCase, root: Window) -> void:
	t.begin("P06-2A · 开局屏牺牲匣预告：没有匣不露；空匣写没有可保护的仍消耗；装一件写能保 1 件；移空回空匣那句；双匣只认编号小的、标 1；不挡出发")
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var g := _setup(root)
		var game = g[0]
		var flow: GameFlow = g[1]
		var setup = g[2]
		var note: RichTextLabel = setup.box_note()
		if note == null or setup.board == null:
			t.check(false, "%s：开局屏有棋盘和预告行" % lang)
			game.queue_free()
			continue
		var name_ := Names.of(flow.items.get_def(BOX))
		t.check(not note.visible, "%s：没有匣：不露" % lang)
		var why0: String = setup.can_depart()
		var box := ItemInstance.create(flow.items.get_def(BOX))
		box.uid = flow.meta.allocate_uid()
		if not setup.board.try_add(box, true):
			for raw in setup.board.items():
				if not (raw as ItemInstance).def.is_bag and not (raw as ItemInstance).is_pinned():
					setup.board.remove((raw as ItemInstance).uid)
			setup.board.try_add(box, true)
		t.check(setup.board.has_item(box.uid), "%s：匣放上棋盘" % lang)
		t.check(note.visible, "%s：有匣：露出来" % lang)
		t.eq(note.get_parsed_text(), UiText.t("setup.box_empty") % name_, "%s：空匣那句" % lang)
		if lang == "zh":
			t.eq(note.get_parsed_text(), "当前没有可保护的物品，战败仍会消耗牺牲匣", "空匣原话")
		var item := ItemInstance.create(_small_def(flow))
		item.uid = flow.meta.allocate_uid()
		t.check(_put_in(setup.board, item, box), "%s：匣里放一件" % lang)
		t.eq(note.get_parsed_text(), UiText.t("setup.box_note") % [name_, 1], "%s：能保 1 件、战败消耗" % lang)
		setup.board.remove(item.uid)
		t.eq(note.get_parsed_text(), UiText.t("setup.box_empty") % name_, "%s：移空：回空匣那句" % lang)
		t.check(setup._board_view.badges.is_empty(), "%s：一只匣不标" % lang)
		var second := ItemInstance.create(flow.items.get_def(BOX))
		second.uid = flow.meta.allocate_uid()
		if setup.board.try_add(second, true):
			var low := box if box.uid < second.uid else second
			t.check(note.get_parsed_text().begins_with(UiText.t("setup.box_many") % [2, name_]), "%s：两只：先说只认标 1 的" % lang)
			t.eq(setup._board_view.badges, {low.uid: "1"}, "%s：编号小的那只标 1" % lang)
			setup.board.remove(second.uid)
			t.check(setup._board_view.badges.is_empty(), "%s：拿掉一只：不再标" % lang)
		else:
			t.check(false, "%s：棋盘放得下第二只匣" % lang)
		t.eq(setup.can_depart(), why0, "%s：有匣不挡出发（出发判定和放匣前一样）" % lang)
		setup.board.remove(box.uid)
		t.check(not note.visible, "%s：匣拿掉：不露" % lang)
		game.queue_free()
		Support.cleanup("char")
	UiText.lang = keep
