## 叠着的东西原地换成另一件、变样、没成退回：一件不丢，原来怎么叠还怎么叠；真放不下就什么都不动
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const Rules := preload("res://tests/inventory/test_stack_01.gd")
const E1 := preload("res://tests/meta/test_envoy_01.gd")
const Joint := preload("res://tests/meta/test_joint_05.gd")
const Scav := preload("res://tests/run/test_scav_make_01.gd")
const J := preload("res://core/meta/joint_services.gd")
const FIRE := &"fire_crystal_low"
const LIGHT := &"lightning_crystal_low"


static func _ids(b: GridInventory) -> Array:
	var out := b.items().filter(func(i: ItemInstance) -> bool: return not i.def.is_bag).map(func(i: ItemInstance) -> String: return String(i.def.id))
	out.sort()
	return out


## 局里的背包换成一只 6×4 的普通包，额度 [param quota]
static func _pack(run: RunState, c: TestSupport.Content, quota := 1) -> GridInventory:
	var b := Rules._board(c, quota)
	b.id = run.board.id
	run.board = b
	return b


static func run_assay(t: TestCase) -> void:
	t.begin("清单 39 · 晶货鉴样：叠在剑上的那枚换完还叠在剑上；守着【一样一件】已经有一枚的，不收钱也不收晶石")
	var c := TestSupport.load_content("free_mode")
	for mode: String in ["叠着", "一样一件"]:
		var s: RunState = Joint._begin(c, 75, J.ASSAY)[1]
		var shop := E1._open(s, Joint.SHOPS[0])
		var b := _pack(s, c)
		var sword := Rules._put(c, b, &"shortsword", Vector2i.ZERO)
		var at := sword.origin + sword.cells()[0] if mode == "叠着" else Vector2i(4, 0)
		var mine := Rules._put(c, b, FIRE, at, 0, mode == "叠着")
		var had := s.wallet.balance
		if mode == "叠着":
			t.check(BoardStack.lower_of(b, mine.uid) == sword, "叠上了")
			t.check(JointModule.of(s).assay(mine.uid, LIGHT) != "", "换成了")
			var got: ItemInstance = b.get_item(b.cell_uid(at))
			t.eq([_ids(b), got.def.id, BoardStack.lower_of(b, got.uid)], [[String(LIGHT), "shortsword"], LIGHT, sword], "换来的在原处，照旧压着剑")
			t.check(s.wallet.balance < had and shop.board.has_item(mine.uid) and not b.has_item(mine.uid), "付了差价，原来那枚归店里")
		else:
			b.vow = BoardVow.new(BoardVow.EACH_ONCE)
			t.check(Rules._put(c, b, LIGHT, Vector2i(4, 2)) != null, "另有一枚")
			t.eq(JointTrade.fit_why(s, mine, LIGHT), UiText.t("rule.stop_each_once") % Names.of(c.items.get_def(LIGHT)), "说得出为什么")
			t.eq(JointModule.of(s).assay(mine.uid, LIGHT), "", "没换")
			t.eq([s.wallet.balance, b.has_item(mine.uid), mine.origin, b.item_count(), JointModule.of(s).used], [had, true, at, 4, false], "钱、晶石、次数都还在")
		s.dispose()
		Support.cleanup(E1.PREFIX)


static func run_gland(t: TestCase) -> void:
	t.begin("腺体分离：叠着的那枚换完还在原处，照旧压着剑")
	var c := TestSupport.load_content("free_mode")
	var s: RunState = Joint._begin(c, 55, J.GLAND)[1]
	s.travel.current_id = Joint.RESTS[0]
	var b := _pack(s, c)
	var sword := Rules._put(c, b, &"shortsword", Vector2i.ZERO)
	var at := sword.origin + sword.cells()[0]
	var mine := Rules._put(c, b, &"fire_gland", at, 0, true)
	s.item_sources[str(mine.uid)] = {"source": "loot"}
	var want: StringName = JointTrade.splits(s, mine, 2)[0]
	t.check(JointModule.of(s).split(mine.uid, want) != "", "换成了")
	var top := b.get_item(b.cell_uid(at))
	t.eq([b.item_count(), top.def.id, BoardStack.lower_of(b, top.uid)], [3, want, sword], "还压着剑")
	s.dispose()
	Support.cleanup(E1.PREFIX)


static func run_seed(t: TestCase) -> void:
	t.begin("清单 40 · 叠在剑上的种子长熟：作物长出来，剑还在；包满了没处长就留着种子，照旧叠着")
	var c := Rules._content()
	for crop: StringName in [&"wild_berry", &"mountain_yam", &"wild_scallion"]:
		for full: bool in [false, true]:
			var f := NodeTrial.new_flow("user://test_swap_seed")
			t.eq(NodeTrial.enter(f, {"kind": "rest", "character": "gardener", "items": "ale"}), "", "进得去")
			var b := _pack(f.run, c)
			var sword := Rules._put(c, b, &"shortsword", Vector2i.ZERO)
			var it := GardenerSeeds.make(f.run, crop)
			t.check(it != null and Rules._move(b, it, sword.origin + sword.cells()[0], 0, true), "%s 叠上了" % crop)
			while full and b.try_add(ItemInstance.create(c.items.get_def(&"knife")), true):
				pass
			while full and b.try_add(ItemInstance.create(c.items.get_def(FIRE)), true):
				pass
			var n := b.item_count()
			var grown := GardenerSeeds.grow(f.run, 99)
			t.eq([b.item_count(), b.has_item(sword.uid), b.has_item(it.uid)], [n, true, grown.is_empty()], "%s 满=%s：一件不少" % [crop, full])
			if not full:
				t.eq(grown.size(), 1, "有地方就长")
			for g in grown:
				t.check(b.get_item(g.uid) == g and g.def.id == crop, "长出来的在包里")
			if grown.is_empty():
				t.eq(BoardStack.lower_of(b, it.uid), sword, "种子照旧压着剑")
			NodeTrial.leave(f)
			NodeTrial.remove_saves(f)


static func run_make(t: TestCase) -> void:
	t.begin("清单 41 · 临时拼装用掉一摞的头一件：剩下的留在原处，压在上面的小刀照旧压着")
	var c := Rules._content()
	for id: StringName in [&"iron_ore", &"beast_hide", &"nail_keg"]:
		var f := Scav._flow(t)
		var b := _pack(f.run, c)
		var pile := Scav._give(f, id, 3)
		var knife := ItemInstance.create(c.items.get_def(&"knife"))
		var put := false
		for rot in 4:
			for cell in pile.cells():
				for k in knife.def.cells_rotated(rot):
					put = put or Rules._move(b, knife, pile.origin + cell - k, rot, true)
		t.check(put and BoardStack.lower_of(b, knife.uid) == pile, "%s 小刀压上了" % id)
		var at := pile.origin
		var ids: Array = [pile.uid] + (pile.state[Scav.Bundle.KEY] as Array)
		var got := f.assemble(Scav._rows(f, [ids[0], Scav._give(f, Scav.CLASP).uid, Scav._give(f, Scav.GEAR).uid]), Makeshift.BLADE)
		t.eq(got["why"], "", "做成了")
		var left := b.get_item(int(ids[1]))
		t.check(left != null and left.stack_count() == 2 and left.origin == at, "%s 剩两件，在原处" % id)
		t.eq(BoardStack.lower_of(b, knife.uid), left, "小刀照旧压着它")
		Scav._done(f)


## 叠着的一件（垫在下面、压在上面、和另一件一起压着）变成 [param to]：编号还在盘上，别的也都在
static func run_turn(t: TestCase) -> void:
	t.begin("会变样的、蒙尘的护符、活根环叠着时变：变不了就等着，一件不丢")
	var c := Rules._content()
	var cases: Array = []
	for id: StringName in ItemChange.TABLE:
		if String(ItemChange.TABLE[id]["to"]) != "":
			cases.append(id)
	for i in 3:
		cases.append([OldCharm.DUSTY[i], 0])
		cases.append([OldCharm.DUSTY[i], 1])
		cases.append([OldCharm.DUSTY[i], 2])
	cases.append(LivingBand.ID)
	var wide: StringName = c.items.ids().filter(func(id: StringName) -> bool:
		var low := ItemInstance.create_preview(c.items.get_def(id), 0, 1)
		return low.def.cell_count() >= BoardStack.WIDE and low.def.shape.size_rotated(0).x <= 4 and low.def.shape.size_rotated(0).y <= 3 and BoardStack.lower_ok(low))[0]     # 遮得了两格的
	var stacked := {}
	for one: Variant in cases:
		for how: String in ["上", "下", "两件"]:
			for rot in 4:
				var b := Rules._board(c, 4)
				var id: StringName = one[0] if one is Array else one
				var it := ItemInstance.create(c.items.get_def(id))
				if one is Array:
					OldCharm.seed_it(it, 5, false)
					it.state[OldCharm.KEY]["shape"] = one[1]
					it.def = OldCharm.shaped_def(it.def, one[1])
				var ok := false
				if how == "下":
					ok = b.place(it, Vector2i(2, 1), rot) and _cover(b, ItemInstance.create(c.items.get_def(LivingBand.ID)), it)
				else:
					var low := Rules._put(c, b, wide if how == "两件" else &"round_shield", Vector2i(1, 1))
					ok = low != null and _cover(b, it, low, rot) and (how == "上" or _cover(b, ItemInstance.create(c.items.get_def(LivingBand.ID)), low))
				if not ok:
					continue
				stacked[how] = int(stacked.get(how, 0)) + 1
				var before := b.items().map(func(i: ItemInstance) -> int: return i.uid)
				before.sort()
				if one is Array:
					OldCharm.identify(b, it, OldCharm.result(it, OldCharm.ATTACK, OldCharm.ATTACK), c.items)
				elif id == LivingBand.ID:
					for _i in LivingBand.MAX_CELLS:
						LivingBand.grow(b, it, 7)
				else:
					ItemChange.change(b, it, c.items.get_def(ItemChange.TABLE[id]["to"]))
				var after := b.items().map(func(i: ItemInstance) -> int: return i.uid)
				after.sort()
				t.eq(after, before, "%s 叠法=%s 朝向 %d" % [one, how, rot])
	t.check(stacked.size() == 3, "三种叠法都真叠上了：%s" % stacked)


## 随便找个能叠上 [param low] 的地方
static func _cover(b: GridInventory, it: ItemInstance, low: ItemInstance, only := -1) -> bool:
	for rot: int in (range(4) if only < 0 else [only]):
		for cell in low.cells():
			for k in it.def.cells_rotated(rot):
				if BoardStack.why(b, it, low.origin + cell - k, rot) == "" and Rules._move(b, it, low.origin + cell - k, rot, true):
					return true
	return false


static func run_back(t: TestCase) -> void:
	t.begin("没成退回：叠好以后下面那件附了魔（本来就不能再垫底），拿起上面或下面的再放回去，照样回原处")
	var c := Rules._content()
	for upper: bool in [true, false]:
		var b := Rules._board(c)
		var sword := Rules._put(c, b, &"shortsword", Vector2i.ZERO)
		var gem := Rules._put(c, b, FIRE, sword.origin + sword.cells()[0], 0, true)
		sword.state[Forge.KEY] = {"a": "x"}
		t.check(not BoardStack.lower_ok(sword), "附了魔的不能垫底")
		var it := gem if upper else sword
		var at := it.origin
		b.begin_batch()
		b.remove(it.uid)
		t.check(b.put_back(it, at, it.rotation), "放回去了")
		b.end_batch()
		t.eq(BoardStack.lower_of(b, gem.uid), sword, "照旧叠着")
