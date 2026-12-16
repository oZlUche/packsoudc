## QA-Faithless-Scout「L1-09 A2 假退选件」（acceptance#star-window-pick 方案 A + QA-Sun-Run 同名行列）：种子 38 原配，26（狂战士）战前屏打开假退。
## 两把同名短剑的键写「名字（r 行 c 列）」，独一件只写名字；当前那件唯一实心，换一把实心跟着换；焦点移到别的键不改选、重建后焦点留在原签；
## 拿掉选的那把再确认被拒（不顶成另一把）；放到别处重开，位置跟着变、剩一把时不带位置；偷袭零次也照常；确认开战扣住的是选的那件实例
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const L4 := preload("res://tests/ui/test_p07_faithless_run_flow.gd")
const A1 := preload("res://tests/ui/test_p07_andreus_feint_run_flow.gd")
const O := preload("res://core/run/faith/p07_andreus_opener.gd")
const E := preload("res://core/run/faith/p07_andreus_opener_effect.gd")


static func _key(pick: Node, uid: int) -> Button:
	return pick.find_child("FeintWeapon_%d" % uid, true, false) as Button if pick != null else null


static func _text(pick: Node, uid: int) -> String:
	var k := _key(pick, uid)
	return k.text if k != null else ""


static func _ons(pick: Node, uids: Array) -> Array:
	return uids.map(func(u: int) -> bool: return PickKey.is_on(_key(pick, u)))


static func _where(inst: ItemInstance) -> String:
	return P07AndreusFeintRun.tx("where") % [Names.of_item(inst), inst.origin.y + 1, inst.origin.x + 1]


static func frame_feint_pick_style(t: TestCase, root: Window) -> void:
	t.begin("QA-Faithless-Scout L1-09 假退选件 · 同名带行列、当前件唯一实心、焦点不改选、拿掉被拒、挪位重开换位置、零次数照常、开战按实例")
	var g := A1._depart(root)
	var flow: GameFlow = g.flow
	var run := flow.run
	if run == null:
		t.check(false, "出发")
		L4._free(g)
		return
	t.check(flow.pick_spawn(A1.ENTRY), "出生点 %d" % A1.ENTRY)
	A1._tough(run)
	t.check(A1._take(t, g, P07AndreusFeintRun.FEINT), "6 级位拿 01S4")
	var swords: Array[ItemInstance] = []
	for it in run.board.items():
		var inst := it as ItemInstance
		if inst == null or inst.def == null:
			continue
		if inst.def.id == &"shortsword":
			swords.append(inst)
	t.eq(swords.size(), 2, "原配背包里两把同名短剑")
	t.check(Support.walk_to(flow, A1.BERSERKER, GameFlow.Screen.PREBATTLE), "走到 26 的战前屏")
	var pre = g.overlay()
	if swords.size() != 2 or pre == null or pre.screen != GameFlow.Screen.PREBATTLE:
		L4._free(g)
		return
	var a := swords[0].uid
	var b := swords[1].uid
	var pick: P07AndreusFeintRunPick = pre.open_feint_pick()
	t.not_null(pick, "按「假退」弹选武器")
	if pick == null:
		L4._free(g)
		return
	# 1 同名带行列，独一件不带
	t.eq([_text(pick, a), _text(pick, b)], [_where(swords[0]), _where(swords[1])], "两把短剑各写行列：%s / %s" % [_where(swords[0]), _where(swords[1])])
	t.check(_text(pick, a) != _text(pick, b), "两键的字不一样")
	var others: Array = []
	for row in pick.data.get("rows", []):
		if not [a, b].has(int(row["uid"])):
			others.append(int(row["uid"]))
	t.check(not others.is_empty() and others.all(func(u: int) -> bool: return _text(pick, u) == Names.of_item(run.board.get_item(u))),
		"独一件只写名字（%s）" % ", ".join(others.map(func(u: int) -> String: return _text(pick, u))))
	# 2 当前件唯一实心，换一把跟着换
	var all: Array = [a, b] + others
	var only := func(u: int) -> Array: return all.map(func(x: int) -> bool: return x == u)
	t.eq(pick.current, a, "开窗默认第一件能选的")
	t.eq(_ons(pick, all), only.call(a), "只有当前那把实心")
	pick.select(b)
	t.eq(_ons(pick, all), only.call(b), "换到另一把：实心跟着换，原来那把不再实心")
	# 3 焦点：独立外框，移到别的键不改选；重建后留在原签
	var ka := _key(pick, a)
	var ring := ka.get_theme_stylebox("focus") as StyleBoxFlat if ka != null else null
	t.check(ring != null and not ring.draw_center and ring.border_color == PickKey.RING, "键盘焦点是签外独立的金框（不填底）")
	t.check(ka != null and ka.focus_mode == Control.FOCUS_ALL, "键能拿键盘焦点")
	if ka != null:
		ka.grab_focus()
	t.eq([pick.current, _ons(pick, [a, b])], [b, [false, true]], "焦点移到 A：确认目标仍是 B，B 仍实心")
	pick.select(b)
	var owner := root.gui_get_focus_owner()
	t.eq(String(owner.name) if owner != null else "", "FeintWeapon_%d" % a, "重建后焦点还在 A 签上")
	# 4 拿掉选的那把再确认：被拒，不顶成同名的另一把
	var off := run.board.remove(b)
	t.eq(pre.feint(b), P07AndreusFeintRun.tx("x_weapon") % P07AndreusFeintRun.tx("w_no_item"), "拿掉 B 再确认：不行，写原因")
	t.eq([run.events.pending_battle.is_empty(), run.has_meta(P07AndreusFeintRun.META)], [false, false], "不开战、没定假退")
	pre.close_feint_pick()
	pick = pre.open_feint_pick()
	t.eq([_key(pick, b) == null, _text(pick, a)], [true, Names.of_item(swords[0])], "重开：B 不在了；只剩一把短剑，不再带位置")
	# 5 放到别处重开：位置跟着变
	var home := off.origin if off != null else Vector2i.ZERO
	var spot := Vector2i(-1, -1)
	if off != null:
		for y in run.board.size.y:
			for x in run.board.size.x:
				if spot.x < 0 and Vector2i(x, y) != home and run.board.can_place_item(off, Vector2i(x, y), off.rotation):
					spot = Vector2i(x, y)
	t.check(spot.x >= 0 and run.board.place(off, spot, off.rotation), "B 放回背包另一处 %s（原 %s）" % [spot, home])
	pre.close_feint_pick()
	pick = pre.open_feint_pick()
	t.eq(_text(pick, b), _where(off), "重开：B 写新位置 %s" % _where(off))
	t.check(_where(off) != P07AndreusFeintRun.tx("where") % [Names.of_item(off), home.y + 1, home.x + 1], "新位置和原位置写法不同")
	# 6 偷袭零次：照常列、照常实心
	pre.close_feint_pick()
	run.skills.uses_left[String(O.AMBUSH)] = 0
	pick = pre.open_feint_pick()
	pick.select(b)
	t.eq([_text(pick, a), _text(pick, b), _ons(pick, [a, b]), pick.find_child("FeintConfirm", true, false) != null],
		[_where(swords[0]), _where(off), [false, true], true], "偷袭零次：两把都带行列、B 实心、能确认")
	# 7 确认：扣住的是 B 这一件实例
	var seen := []
	run.events.battle_finished.connect(func(_n: MapNode, res: BattleResult, _won: bool) -> void: seen.append(res))
	pick.confirm()
	t.eq(seen.size(), 1, "确认：打了一场")
	if not seen.is_empty():
		var holds := O.lines_of((seen[0] as BattleResult).log).filter(func(r: Dictionary) -> bool: return String(r["act"]) == E.A_HOLD)
		t.eq(holds.map(func(r: Dictionary) -> int: return int(r["uid"])), [b], "开场扣住的是选的那把（实例 %d），不是同名的另一把" % b)
	L4._free(g)
	Support.cleanup(A1.PREFIX)
