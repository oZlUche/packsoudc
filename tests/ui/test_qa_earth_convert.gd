## QA-Earth-Convert · 1N 神坛改信预览返修（docs/collaboration/qa/未解决区/QA-Earth-Convert.md「追加 1N 神坛」，裁定 acceptance.md#altar-review）：
## 件数与文案：保留物品按棋盘、暂存区、保险区合计，写「保留物品 N 件 / Items kept · N」；英文补选只有一类写 “Redraws:”、两类都有写 “Redraws in order:”，各带次数，
##   没有的那类不写；同名同状态的停掉 / 消失 / 正摆着的牌合一行。
## 限一次提示：固定在确认键上方，不在滚动的清单里。
## 旧确认（构造）：打开后走到的点、开着的神坛、存档位、本局对象（读档）、下拉目标变了 —— 确认都不改、不写档、不扣次；
##   重新查看看下拉此刻那位；收起后的旧回调、连点不再改。
## 焦点：还给打开前的、仍在这块神坛屏上且可见的那一个；原来无焦点不给；被藏起、离页、焦点已到别处都不抢。
extends RefCounted

const Rule := preload("res://tests/run/test_p07_altar_preview.gd")
const Ui := preload("res://tests/ui/test_p07_altar_preview.gd")
const Support := preload("res://tests/run/flow_support.gd")


static func _open(f: GameFlow, root: Window, god: StringName = &"brute") -> Dictionary:
	var screen := Ui._screen(f, root)
	Ui._select(screen, god)
	Ui._key(screen).pressed.emit()
	return {"screen": screen, "p": screen.altar_preview()}


static func _texts(p: Node, pattern: String) -> Array:
	return p.find_children(pattern, "Label", true, false).map(func(l: Label) -> String: return l.text)


static func _done(f: GameFlow, screen: Node) -> void:
	if screen != null and is_instance_valid(screen):
		screen.free()
	f.run.dispose()
	Support.cleanup(Rule.PREFIX)


static func frame_items_and_redraw(t: TestCase, root: Window) -> void:
	t.begin("QA-Earth-Convert 1N · 保留物品按三处合计写「保留物品 N 件」；补选只列有的类和先后；同名停掉 / 消失合一行")
	var f := Rule._flow(&"earth")
	var run := f.run
	var safe := SafeModule.of(run)
	var moved := 0
	for it in run.board.items().duplicate():
		var inst := it as ItemInstance
		if moved >= 2 or run.board.acts_as_bag(inst.def):
			continue
		if moved == 0 and run.board.remove(inst.uid) != null:
			t.check(run.storage.admit(inst), "一件挪进暂存区")
			moved += 1
		elif moved == 1 and safe != null and safe.inventory != null and run.board.remove(inst.uid) != null:
			t.check(safe.inventory.try_add(inst, true), "一件挪进保险区")
			moved += 1
	var plain: ItemDef = null
	for it in run._owned_now():
		if plain == null and not run.board.acts_as_bag((it as ItemInstance).def):
			plain = (it as ItemInstance).def
	var extra := ItemInstance.create(plain)
	t.check(run.storage.admit(extra), "暂存区再放一件新的")
	var total := run._owned_now().size()
	var r := _open(f, root)
	var p: P07AltarPreview = r["p"]
	t.not_null(p, "打开预览")
	if p == null:
		_done(f, r["screen"])
		return
	t.eq((p.info["items_kept"] as Array).size(), total, "保留件数 = 棋盘 + 暂存区 + 保险区（%d）" % total)
	t.check((p.info["items_kept"] as Array).has(extra.uid), "暂存区里的新件也算")
	t.eq((p.info["items_gone"] as Array).size(), 0, "没有消失的")
	var texts := _texts(p, "PreviewLine*")
	t.check(texts.has(P07AltarPreview.tx("items") % total), "写「保留物品 %d 件」" % total)
	t.check(not texts.any(func(s: String) -> bool: return s.contains("背包")), "不再写「背包 N 件」")
	# 同名合计（构造：两件同名的同时停掉、同时消失）
	var twin := ItemInstance.create(extra.def)
	t.check(run.storage.admit(twin), "再放一件同名的")
	p.info["temp_stopped"] = [extra.uid, twin.uid]
	p.info["items_gone"] = [extra.uid, twin.uid]
	var lines := p.lines()
	var name := Names.of_item(extra)
	var stop := lines.filter(func(s: String) -> bool: return s.begins_with(P07AltarPreview.tx("stop").split("%")[0]))
	t.eq(stop.size(), 1, "两件同名停掉：一行")
	t.check(not stop.is_empty() and String(stop[0]).contains(P07AltarPreview.tx("times") % [name, 2]), "写 ×2（%s）" % str(stop))
	var gone := lines.filter(func(s: String) -> bool: return s.begins_with(P07AltarPreview.tx("gone").split("%")[0]))
	t.check(gone.size() == 1 and String(gone[0]).contains(P07AltarPreview.tx("times") % [name, 2]), "消失也单列、合一行（%s）" % str(gone))
	var lost: Array = (p.info["lost"] as Dictionary).keys()
	if not lost.is_empty():
		p.info["old_offer"] = [lost[0], lost[0], lost[0]]
		var offered := p.lines().filter(func(s: String) -> bool: return s.begins_with(P07AltarPreview.tx("void").split("%")[0]))
		t.check(offered.size() == 1 and String(offered[0]).contains(P07AltarPreview.tx("times") % [p.card_name(StringName(String(lost[0]))), 3]), "正摆着的同名牌合计 ×3（%s）" % str(offered))
	# 补选：中英文
	var was := UiText.lang
	UiText.lang = "en"
	t.eq(P07AltarPreview.redraw_text(1, 2), "Redraws in order: Transformations ×1, base cards ×2", "英文：按先后列两类各自数量")
	t.eq(P07AltarPreview.redraw_text(0, 1), "Redraws: base cards ×1", "英文：没有的那类不写；只有一类只报类别与次数，不写先后")
	t.check(not P07AltarPreview.redraw_text(1, 1).contains("picks"), "英文：不写 picks")
	t.eq(P07AltarPreview.tx("items") % 3, "Items kept · 3", "英文：Items kept · N")
	UiText.lang = "zh"
	t.eq(P07AltarPreview.redraw_text(1, 2), "补选：质变 1 次、基础牌 2 次，先质变后基础", "中文：两类都有，写先后")
	t.eq(P07AltarPreview.redraw_text(2, 0), "补选：质变 2 次", "中文：只有一类")
	t.eq(P07AltarPreview.redraw_text(0, 0), "", "两类都没有：不写这一行")
	UiText.lang = was
	_done(f, r["screen"])


static func frame_tail_with_confirm(t: TestCase, root: Window) -> void:
	t.begin("QA-Earth-Convert 1N · 「本趟只能改一次」固定在确认键上方，不在滚动清单里；作废后一起收掉")
	var f := Rule._flow(&"earth")
	var r := _open(f, root)
	var p: P07AltarPreview = r["p"]
	var scroll: ScrollContainer = p.find_child("PreviewScroll", true, false) if p != null else null
	var tail: Control = p.find_child("PreviewTail", true, false) if p != null else null
	var confirm: Button = p.find_child("PreviewConfirm", true, false) if p != null else null
	t.check(scroll != null and tail != null and confirm != null, "清单、固定行、确认键都在")
	if scroll == null or tail == null or confirm == null:
		_done(f, r["screen"])
		return
	t.eq(_texts(tail, "PreviewTail*"), [P07AltarPreview.tx("once"), P07AltarPreview.tx("no_peek")], "固定行：限一次、不显示补选")
	t.check(not scroll.is_ancestor_of(tail), "固定行不在滚动区里")
	t.check(not _texts(scroll, "*").has(P07AltarPreview.tx("once")), "滚动区里没有限一次")
	t.check(tail.visible and confirm.visible, "和确认键一起显示")
	t.check(tail.get_index() > scroll.get_index() and tail.get_index() < confirm.get_parent().get_index(), "顺序：清单 → 固定行 → 键")
	LevelModule.of(f.run).gain(1.0, &"test")
	p.confirm()
	t.check(not tail.visible and _texts(tail, "PreviewTail*").is_empty(), "预览作废：固定行一起收掉")
	p.look_again()
	t.check(tail.visible and p.still_valid(), "重看：回来")
	_done(f, r["screen"])


## 打开预览、先存一次档，[param change] 改一样东西，确认应被拒、不改不写档不扣次；[param undo] 还原
static func _stale_case(t: TestCase, root: Window, tag: String, change: Callable, undo: Callable = Callable()) -> void:
	var f := Rule._flow(&"earth")
	var altar := AltarModule.of(f.run)
	altar.node = f.run.current_node().id     # 真实进神坛时由 altar_opened 记下（测试直接开屏，这里补上）
	t.check(f.save(), "%s：先存一次" % tag)
	var path0 := f.save_path
	var disk := Ui._file(path0)
	var r := _open(f, root)
	var p: P07AltarPreview = r["p"]
	t.check(p != null and p.still_valid(), "%s：打开时有效" % tag)
	change.call(f, r["screen"])
	t.check(p != null and not p.still_valid(), "%s：之后作废" % tag)
	t.eq(p.confirm() if p != null else "x", "", "%s：确认不改" % tag)
	t.eq(p.reason if p != null else "", P07AltarPreview.R_STALE, "%s：要求重看" % tag)
	t.eq([f.run.selected_faith, f.run.faith_converted], [&"earth", false], "%s：还奉大地、没扣次" % tag)
	t.eq(Ui._file(path0), disk, "%s：原档不动" % tag)
	t.check(f.save_path == path0 or not FileAccess.file_exists(f.save_path), "%s：新位置也没写" % tag)
	if undo.is_valid():
		undo.call(f, r["screen"])
	_done(f, r["screen"])


static func frame_stale_callbacks(t: TestCase, root: Window) -> void:
	t.begin("QA-Earth-Convert 1N · 旧确认（构造）：换了点、神坛关了、读档、换存档位、下拉换目标都要重看；收起后的旧回调与连点不改")
	_stale_case(t, root, "走到别的点", func(f: GameFlow, _s: Node) -> void:
		var here := f.run.travel.current_id
		for id in f.run.map.node_ids():
			if id != here:
				f.run.travel.current_id = id
				break)
	_stale_case(t, root, "离开神坛", func(f: GameFlow, _s: Node) -> void:
		AltarModule.of(f.run).node = -1)
	var kept := {}
	_stale_case(t, root, "读档换了一份局", func(f: GameFlow, _s: Node) -> void:
		kept["run"] = f.run
		f.run = RunState.from_dict(JSON.parse_string(JSON.stringify(f.run.to_dict())), f.run.chapter, f.run.items, f.run.enemies, f.run.sets),
		func(f: GameFlow, _s: Node) -> void:
			f.run.dispose()
			f.run = kept["run"])
	var path := {}
	_stale_case(t, root, "换存档位", func(f: GameFlow, _s: Node) -> void:
		path["p"] = f.save_path
		f.save_path = String(f.save_path) + ".other"
		RunSave.remove(f.save_path),     # 上一次跑剩下的先清掉
		func(f: GameFlow, _s: Node) -> void:
			RunSave.remove(f.save_path)
			f.save_path = path["p"])
	_stale_case(t, root, "下拉换了目标", func(_f: GameFlow, s: Node) -> void:
		Ui._select(s, &"sun"))
	# 下拉换目标后重看：看此刻那位，确认改的就是它
	var g := Rule._flow(&"earth")
	var r := _open(g, root)
	var p: P07AltarPreview = r["p"]
	Ui._select(r["screen"], &"sun")
	p.look_again()
	t.eq(p.god, &"sun", "重看：看下拉此刻那位")
	t.check(p.still_valid() and p.confirm() != "" and g.run.selected_faith == &"sun", "确认：改奉的正是预览的那位")
	_done(g, r["screen"])
	# 收起后的旧回调、确认后连点
	var h := Rule._flow(&"earth")
	r = _open(h, root)
	p = r["p"]
	var confirm: Button = p.find_child("PreviewConfirm", true, false)
	p.cancel()
	confirm.pressed.emit()     # 同一帧里旧的确认键回调
	t.eq(p.confirm(), "", "收起后：旧回调不改")
	t.eq([h.run.selected_faith, h.run.faith_converted], [&"earth", false], "收起后：还奉大地、没扣次")
	_done(h, r["screen"])


static func frame_focus(t: TestCase, root: Window) -> void:
	t.begin("QA-Earth-Convert 1N · 焦点：还给同屏可见的原控件；原来无焦点不给；原控件藏起、离页、焦点已到新页都不抢")
	var cases := ["back", "none", "hidden", "left", "moved"]
	for c in cases:
		var f := Rule._flow(&"earth")
		var screen := Ui._screen(f, root)
		var holder := Button.new()
		holder.focus_mode = Control.FOCUS_ALL
		screen.add_child(holder)
		var other := Button.new()     # 另一页的控件
		other.focus_mode = Control.FOCUS_ALL
		root.add_child(other)
		if c == "none":
			root.gui_release_focus()
		else:
			holder.grab_focus()
		Ui._select(screen, &"brute")
		Ui._key(screen).pressed.emit()
		var p: P07AltarPreview = screen.altar_preview()
		match c:
			"hidden":
				holder.visible = false
			"left":
				screen.visible = false     # 神坛屏已经不在场
			"moved":
				other.grab_focus()     # 新页面拿了焦点
		if p != null:
			p.cancel()
		var now := root.gui_get_focus_owner()
		match c:
			"back":
				t.check(now == holder, "还给打开前那一个")
			"none":
				t.check(now == null, "原来无焦点：不给")
			"hidden":
				t.check(now == null, "原控件藏起：不给")
			"left":
				t.check(now == null, "离页：不抢")
			"moved":
				t.check(now == other, "焦点已到新页：不抢")
		other.free()
		_done(f, screen)
