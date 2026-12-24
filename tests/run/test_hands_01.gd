## HANDS-01 要自己动手的四件事：四则各摆成、摆不成、放弃一次；没了的和事先标的一致；借来的、任务的、绑定的不会没；
## 读档不重抽形状和数；常见背包各有办法；没换到的点一个字不动
extends RefCounted

const PREFIX := "user://hands_01"
const Check := preload("res://tools/hands_check.gd")
const H := preload("res://core/run/hands_table.gd")


## 站到这一则上，点「动手」
static func _open(f: GameFlow, eid: StringName, items: String, s := 1) -> HandsTable:
	NodeTrial.leave(f)
	f.meta.board = null
	var why := NodeTrial.enter(f, {"id": String(eid), "items": "bag_leather", "coins": 0, "seed": s})
	for id in items.split(",", false):
		f.run.storage.admit(ItemInstance.create(f.items.get_def(StringName(id)), 0))
	if why != "" or not f.choose_event(0):
		push_error("打不开 %s：%s" % [eid, why])
		return null
	return f.run.cart as HandsTable


## 从背包、地上拿一件摆上去
static func _lay(f: GameFlow, id: String, at: Vector2i, rot := 0) -> ItemInstance:
	var table := f.run.cart as HandsTable
	for from: ItemContainer in [f.run.board, f.run.storage]:
		for inst: ItemInstance in from.items():
			if inst.def.id == StringName(id) and table.why_not(inst) == "" and table.bed.can_place_def(inst.def, at, rot):
				from.remove(inst.uid)
				table.bed.place(inst, at, rot)
				return inst
	return null


static func _uids(f: GameFlow) -> Array:
	var out := f.run._owned_now().map(func(i: ItemInstance) -> int: return i.uid)
	out.sort()
	return out


static func _find(f: GameFlow, id: String) -> ItemInstance:
	for inst: ItemInstance in f.run._owned_now():
		if inst.def.id == StringName(id):
			return inst
	return null


static func run_text(t: TestCase) -> void:
	t.begin("HANDS-01 · 四则都导进来了，中英文齐；天平上的数写成字，15 到 30 之间")
	var f := NodeTrial.new_flow(PREFIX)
	for eid in H.EVENTS:
		NodeTrial.leave(f)
		NodeTrial.enter(f, {"id": String(eid), "items": "shortsword"})
		var def := f.run.events.pending_event()
		t.eq([def.id, def.options.size(), def.titles.has("en"), def.texts.has("en")], [eid, 2, true, true], "%s" % eid)
		var ctx := TextTemplate.context_for(f.run, f.run.current_node())
		for lang in ["", "en"]:
			t.check(not TextTemplate.render(def.text_for(lang), ctx).contains("{"), "正文没剩占位符")
		t.check(f.choose_event(1), "走开")
		if f.screen == GameFlow.Screen.EVENT:
			t.check(eid == H.WINDOW and str(f.last_payload.get("detail", {})).contains("没事，天快亮了。"), "窗：走开时那一句")
			f.resume()
		t.check(f.run.current_node().is_visited() and f.screen == GameFlow.Screen.MAP, "走开就算过了")
	var seen := {}
	for s in 200:
		var n := MapNode.new()
		n.content_seed = s
		seen[H.target(n)] = H.weight_words(n)
	t.eq([seen.size(), seen.keys().min(), seen.keys().max(), seen[23]], [16, 15, 30, "二十三"], "十六个数都出，写法对得上")
	NodeTrial.leave(f)


static func run_bridge(t: TestCase) -> void:
	t.begin("HANDS-01 · 桥：没连上、太轻都过不去；过去以后标着的最轻那件掉了，别的还你；掉的 5 重给史诗，轻一些的三件稀有里挑一件")
	var f := NodeTrial.new_flow(PREFIX)
	var table := _open(f, H.BRIDGE, "shortsword,linen_bolt,wooden_stick,rope_coil")
	t.eq([f.screen, table.bed.size], [GameFlow.Screen.HANDS, Vector2i(5, 2)], "开了 5×2 的板子")
	var before := _uids(f)
	f.run.board.try_add(f.run.storage.remove(_find(f, "rope_coil").uid))     # 背包里、地上的都能用
	t.check(not table.judge()["ok"] and f.finish_hands() != "", "空着过不去")
	var sword := _find(f, "shortsword").def
	var cells := sword.cells_rotated(0)
	var flat := 0 if cells.map(func(c: Vector2i) -> int: return c.x).max() > 0 else 1
	_lay(f, "shortsword", Vector2i(0, 0), flat)
	t.eq([table.judge()["joined"], table.judge()["ok"]], [false, false], "只有一头")
	t.eq(_uids(f), before, "放着的也算手上的")
	f.hide_overlay()
	t.eq([_uids(f), f.run.cart == null, f.run.current_node().is_visited()], [before, true, false], "放弃：全退回来，点没用掉")
	t.check(f.reopen_node() and f.choose_event(0), "站着还能再摆")
	table = f.run.cart
	t.check(_solve_real(f), "摆成了")
	var doomed: Array = table.judge()["doomed"]
	var least: int = table._road().map(func(i: ItemInstance) -> int: return ItemWeight.of(i.def)).min()
	t.eq([doomed.size(), ItemWeight.of(doomed[0].def)], [1, least], "标的是最轻的")
	var gone: int = doomed[0].uid
	var prizes := table.prizes.duplicate()
	t.eq([prizes.size(), prizes.all(func(id: StringName) -> bool: return f.items.get_def(id).rarity == 2 and prizes.count(id) == 1)], [3, true], "对岸三件不重样的稀有")
	t.eq(table.judge()["epic"], ItemWeight.of(doomed[0].def) >= 5, "够不够重看标着的那件")
	t.eq(H.open(f.run).prizes, prizes, "再开还是这三件")
	var heavy: bool = table.judge()["epic"]
	t.eq(f.finish_hands([2]), "", "过去了")
	var now := _uids(f)
	t.eq(before.filter(func(u: int) -> bool: return not now.has(u)), [gone], "没了的就是标着的那件")
	var fresh := f.run._owned_now().filter(func(i: ItemInstance) -> bool: return not before.has(i.uid))
	t.eq(fresh.map(func(i: ItemInstance) -> int: return i.def.rarity), [3 if heavy else 2], "多了一件")
	t.check(heavy or fresh[0].def.id == prizes[2], "轻的那档：给的就是挑的那件")
	t.check(f.screen == GameFlow.Screen.EVENT, "结果页")
	f.resume()
	t.check(f.run.current_node().is_visited() and not f.reopen_node(), "一局只这一次")
	# 全用沉的搭：最轻的也有 5 重
	var bulky: Array = f.items.ids().filter(func(id: StringName) -> bool:
		var d := f.items.get_def(id)
		return not d.is_bag and d.rarity <= 2 and not d.is_commission() and ItemWeight.of(d) >= H.BRIDGE_HEAVY and Vector2i(3, 1) in [d.cells_rotated(0).max() + Vector2i.ONE, d.cells_rotated(1).max() + Vector2i.ONE] and MetaState.keeps(d))
	t.check(not heavy and not bulky.is_empty(), "上面走的是轻的那档")
	if not bulky.is_empty():
		var one := String(bulky[0])
		table = _open(f, H.BRIDGE, "%s,%s" % [one, one])
		t.check(_solve_real(f) and table.judge()["epic"], "掉的有 5 重")
		before = _uids(f)
		f.finish_hands([1])
		t.eq(f.run._owned_now().filter(func(i: ItemInstance) -> bool: return not before.has(i.uid)).map(func(i: ItemInstance) -> int: return i.def.rarity), [3], "给史诗")
	NodeTrial.leave(f)


## 用检查脚本的办法摆，但摆的是手上真的那几件
static func _solve_real(f: GameFlow) -> bool:
	var table := f.run.cart as HandsTable
	var plan := HandsTable.bare(f.run.current_node())
	var mine := f.run._owned_now().filter(func(i: ItemInstance) -> bool: return table.why_not(i) == "")
	var copies := mine.map(func(i: ItemInstance) -> ItemInstance: return ItemInstance.create_preview(i.def, 0, i.uid))
	if not Check.solve(plan, copies):
		return false
	for copy: ItemInstance in plan.bed.items():
		for from: ItemContainer in [f.run.board, f.run.storage]:
			var inst := from.get_item(copy.uid - ItemInstance.PREVIEW_UID_BASE)
			if inst != null:
				from.remove(inst.uid)
				table.bed.place(inst, copy.origin, copy.rotation)
	return true


static func run_scale(t: TestCase) -> void:
	t.begin("HANDS-01 · 天平：差太多不行；正好 60 金加一件稀有，差 1 只有 60 金；东西都还你")
	var f := NodeTrial.new_flow(PREFIX)
	var exact := 0
	var near := 0
	for s in range(1, 25):
		var table := _open(f, H.SCALE, "shortsword,steel_ingot,steel_ingot,rope_coil,linen_bolt", s)
		var before := _uids(f)
		if s == 1:
			_lay(f, "rope_coil", Vector2i.ZERO)
			t.check(not table.judge()["ok"] and f.finish_hands() != "" and f.run.wallet.balance == 0, "差得远：没动静")
			f.hide_overlay()
			t.eq(_uids(f), before, "收起全还")
			continue
		if not _solve_real(f):
			continue
		var off := int(table.judge()["off"])
		if (off == 0 and exact > 0) or (off == 1 and near > 0):
			continue
		t.eq([f.finish_hands(), f.run.wallet.balance], ["", 60], "60 金")
		var now := _uids(f)
		t.check(before.all(func(u: int) -> bool: return now.has(u)), "东西都还你")
		var fresh := f.run._owned_now().filter(func(i: ItemInstance) -> bool: return not before.has(i.uid)).map(func(i: ItemInstance) -> int: return i.def.rarity)
		t.eq(fresh, [2] if off == 0 else [], "正好才有稀有")
		exact += int(off == 0)
		near += int(off == 1)
	t.check(exact > 0 and near > 0, "正好、差 1 都碰上了（%d、%d）" % [exact, near])
	NodeTrial.leave(f)


static func run_window(t: TestCase) -> void:
	t.begin("HANDS-01 · 窗：三个洞形状不同；形状刚好才算；堵几个给几份，体力和钱自己挑；堵上的留下")
	var f := NodeTrial.new_flow(PREFIX)
	for s in 30:
		var n := MapNode.new()
		n.content_seed = s
		n.content["event"] = String(H.WINDOW)
		var shapes := H.hole_shapes(n)
		var sizes := shapes.map(func(c: Array) -> int: return c.size())
		var bare := HandsTable.bare(n)
		if shapes.size() != 3 or sizes.min() < 2 or sizes.max() > 4 or bare.bed.free_cell_count() != sizes[0] + sizes[1] + sizes[2]:
			t.check(false, "第 %d 个窗不对" % s)
	var kit := "rope_coil,linen_bolt,wooden_stick,steel_ingot,shortsword,knife,pine_resin,wool_cloth"
	var done := false
	for s in range(1, 40):
		var table := _open(f, H.WINDOW, kit, s)
		if not _solve_real(f) or (table.judge()["filled"] as Array).count(true) < 2:
			continue
		f.run.vitality.spend(1, &"test")
		var filled: Array = table.judge()["filled"]
		var n := filled.count(true)
		var marked: Array = table.judge()["doomed"].map(func(i: ItemInstance) -> int: return i.uid)
		var before := _uids(f)
		var hp := f.run.vitality.current
		t.eq(f.finish_hands([filled.find(true)]), "", "堵上了")
		var now := _uids(f)
		var gone := before.filter(func(u: int) -> bool: return not now.has(u))
		marked.sort()
		t.eq(gone, marked, "没了的就是标着的")
		t.eq([f.run.vitality.current - hp, f.run.wallet.balance], [1, H.HOLE_COINS * (n - 1)], "一个要体力，别的要钱")
		done = true
		break
	t.check(done, "碰上了能堵两个的窗")
	var poor := _open(f, H.WINDOW, "shortsword")
	t.check(not poor.judge()["ok"] and f.finish_hands() != "", "一个都没堵：收不了工")
	NodeTrial.leave(f)


static func run_picnic(t: TestCase) -> void:
	t.begin("HANDS-01 · 一桌：不能吃的放不上去；一格的只够一个人，长的够两个；四个人都有，下一次升级多一张牌")
	var f := NodeTrial.new_flow(PREFIX)
	var items := f.items
	var foods := items.ids().filter(func(id: StringName) -> bool: return FoodModule.is_edible(items.get_def(id)) and not items.get_def(id).has_tag(&"unique"))
	var small: Array = foods.filter(func(id: StringName) -> bool: return items.get_def(id).cell_count() == 1)
	var long: Array = foods.filter(func(id: StringName) -> bool: return items.get_def(id).cell_count() == 2)
	t.check(small.size() > 0 and long.size() > 0, "一格、两格的吃的都有")
	var one := String(small[0])
	var two := String(long[0])
	var table := _open(f, H.PICNIC, "shortsword,%s,%s,%s,%s,%s" % [one, one, one, two, two])
	t.eq(table.why_not(_find(f, "shortsword")), H.WHY_FOOD, "剑不能吃")
	_lay(f, one, Vector2i.ZERO)
	t.eq(table.judge()["fed"].count(true), 1, "角上一格也只够一个人")
	_lay(f, one, Vector2i(1, 1))
	t.eq(table.judge()["fed"].count(true), 1, "摆在正中间谁也够不着")
	_lay(f, one, Vector2i(2, 2))
	t.eq(table.judge()["fed"].count(true), 2, "再给一个人")
	var before := _uids(f)
	t.eq(f.finish_hands(), "", "两个人也能开饭")
	var gave := func() -> int: return f.run._owned_now().filter(func(i: ItemInstance) -> bool: return not before.has(i.uid)).size()
	var ate := func() -> int: return before.filter(func(u: int) -> bool: return not _uids(f).has(u)).size()
	t.eq([gave.call(), ate.call()], [3, 3], "回三份材料，摆上去的三件都吃了")
	t.eq(LevelModule.of(f.run).wider, LevelModule.Wider.NONE, "没管全：不多牌")
	table = _open(f, H.PICNIC, "%s,%s,%s,%s" % [one, one, two, two])
	t.check(_solve_real(f) and table.judge()["fed"].count(true) == 4, "四个人都有")
	var held := _uids(f)
	f.finish_hands()
	t.eq(f.run._owned_now().filter(func(i: ItemInstance) -> bool: return not held.has(i.uid)).size(), 5, "五份材料")
	var level := LevelModule.of(f.run)
	var back := RunState.from_dict(f.run.to_dict(), f.run.chapter, f.items, f.enemies, f.sets)
	t.eq(LevelModule.of(back).wider, LevelModule.Wider.WAITING, "读档还记着")
	level.gain(500.0, &"test")
	var base: int = level.rules().choices
	t.check(level.pending() >= 2, "欠着两次选牌")
	t.eq(level.offer().size(), base + 1, "这一次多一张")
	level.pick(0)
	t.eq(level.offer().size(), base, "只多一次")
	NodeTrial.leave(f)


static func run_safe(t: TestCase) -> void:
	t.begin("HANDS-01 · 锁着的、借来的、任务的：借用的两则能放，做完还在；会用掉的两则放不上去；包都不行")
	var f := NodeTrial.new_flow(PREFIX)
	var table := _open(f, H.BRIDGE, "shortsword,steel_ingot,rope_coil")
	var sword := _find(f, "shortsword")
	t.eq(table.why_not(_find(f, "bag_leather")), MineCart.WHY_BAG, "包不行")
	for mark in [func() -> void: sword.set_locked(true), func() -> void:
		sword.set_locked(false)
		sword.state["role_loan"] = true, func() -> void:
		sword.state.erase("role_loan")
		sword.state[ItemInstance.ISSUED_KEY] = "x"]:
		mark.call()
		t.eq([table.why_not(sword), table.can_lose(sword)], ["", false], "桥上能放，不会没")
	table.kind = H.WINDOW
	t.check(table.why_not(sword) != "", "窗上放不上去")
	table.kind = H.BRIDGE
	# 路上只有拿不走的：过去了谁也不掉
	table = _open(f, H.BRIDGE, "shortsword,shortsword,shortsword,steel_ingot")
	for inst: ItemInstance in f.run._owned_now():
		inst.set_locked(true)
	for inst: ItemInstance in f.run._owned_now():
		if inst.def.id == &"steel_ingot":
			inst.set_locked(false)
	t.check(_solve_real(f), "摆得成")
	for inst: ItemInstance in table.bed.items():
		inst.set_locked(true)
	var before := _uids(f)
	t.eq(table.judge()["doomed"], [], "没有标会掉的")
	f.finish_hands()
	var now := _uids(f)
	t.check(before.all(func(u: int) -> bool: return now.has(u)), "一件没少")
	NodeTrial.leave(f)


static func run_reload(t: TestCase) -> void:
	t.begin("HANDS-01 · 读档：形状和数不变，摆到一半的退回背包，还能再摆")
	var f := NodeTrial.new_flow(PREFIX)
	for eid in [H.SCALE, H.WINDOW]:
		var table := _open(f, eid, "shortsword,steel_ingot,rope_coil", 5)
		var was := [H.target(f.run.current_node()), H.hole_shapes(f.run.current_node())]
		var before := _uids(f)
		_solve_real(f)
		if table.bed.item_count() == 0:
			var any: ItemInstance = f.run._owned_now().filter(func(i: ItemInstance) -> bool: return table.why_not(i) == "")[0]
			f.run.board.remove(any.uid)
			f.run.storage.remove(any.uid)
			table.bed.try_add(any)
		var d: Variant = JSON.parse_string(JSON.stringify(f.run.to_dict()))
		var back := RunState.from_dict(d, f.run.chapter, f.items, f.enemies, f.sets)
		var uids := back._owned_now().map(func(i: ItemInstance) -> int: return i.uid)
		uids.sort()
		t.eq([uids, back.cart == null], [before, true], "东西都在")
		t.eq([H.target(back.current_node()), H.hole_shapes(back.current_node())], was, "形状和数没变")
		t.check(bool(back.current_node().content.get("revisit_event", false)), "还能再打开")
		back.dispose()
	NodeTrial.leave(f)


static func run_place(t: TestCase) -> void:
	t.begin("HANDS-01 · 投放：一则最多一次，只换普通事件，没换到的点不动；教程图没有")
	var f := NodeTrial.new_flow(PREFIX)
	f.skip_prologue()
	var total := 0
	for ch in [&"free_mode", &"tangled_wood", &"stranded_hulk"]:
		var c := f.chapter_of(ch)
		f.meta.grant_unlock(StringName("main:" + String(ch)))
		var hits := 0
		for s in range(1, 13):
			NodeTrial.leave(f)
			f.meta.board = null
			if f.begin(c, f.loadout_of(&"standard"), s) == null:
				continue
			var run := f.run
			var ids: Array = run.map.node_ids().map(func(id: int) -> String: return String(run.map.get_node(id).content.get("event", ""))).filter(func(e: String) -> bool: return H.EVENTS.has(StringName(e)))
			hits += ids.size()
			for e in H.EVENTS:
				if ids.count(String(e)) > 1:
					t.check(false, "%s 种子 %d：%s 出了两次" % [ch, s, e])
			# 换回普通事件再放一遍：只动换到的点，而且和刚才一样
			var now := {}
			for id in run.map.node_ids():
				now[id] = JSON.stringify(run.map.get_node(id).to_dict())
				if H.kind_at(run.map.get_node(id)) != &"":
					run.map.get_node(id).content["event"] = "event_cache"
			var mid := {}
			for id in run.map.node_ids():
				mid[id] = JSON.stringify(run.map.get_node(id).to_dict())
			H.place(run)
			for id in run.map.node_ids():
				var n := run.map.get_node(id)
				var same := JSON.stringify(n.to_dict())
				if same != (now[id] if H.kind_at(n) != &"" else mid[id]):
					t.check(false, "%s 种子 %d：点 %d 多动了" % [ch, s, id])
		t.check(hits > 0, "%s：12 局里 %d 则" % [ch, hits])
		total += hits
	t.check(total < 36 * 3, "不是满地都是（%d）" % total)
	var off := f.chapter_of(&"free_mode").duplicate() as ChapterDef
	off.hands_share = 0.0
	for s in range(1, 13):
		NodeTrial.leave(f)
		f.meta.board = null
		if f.begin(off, f.loadout_of(&"standard"), s) != null and f.run.map.node_ids().any(func(id: int) -> bool: return H.kind_at(f.run.map.get_node(id)) != &""):
			t.check(false, "份额 0 还是出了：种子 %d" % s)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)


static func run_bags(t: TestCase) -> void:
	t.begin("HANDS-01 · 常见背包路上各有办法（tools/hands_check.gd）")
	for row: Dictionary in Check.survey(6, [true], [&"standard", &"brawler", &"scavenger", &"preset_ranger"] as Array[StringName]):
		t.check(row["rate"] > 0.0, "%s · %s：%d%%" % [row["kit"], row["event"], roundi(row["rate"] * 100.0)])
