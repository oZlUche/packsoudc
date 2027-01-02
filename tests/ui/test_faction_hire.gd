## FACTION-HIRE（docs/plans/faction-hire.md）第 1 步：一趟雇零到三项专精，从出征页选、付钱、进局、读档到结算。
## 随队工匠 + 标本研究 + 采种人三项共存；旧存档转成一项
extends RefCounted

const F := preload("res://tests/ui/test_faction_specialty.gd")
const F2 := preload("res://tests/ui/test_faction_specialty_2.gd")
const T4 := preload("res://tests/ui/test_faction_04.gd")
const THREE := {"legion": 25, "society": 25, "growers": 25, "cartographers": 25, "greylamp": 10, "envoy": 9}


static func _ids(all: Array) -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(all)
	return out


static func run_quote(t: TestCase) -> void:
	t.begin("FACTION-HIRE · 报价：0/15/45/105，先后无关，试用不计费，重复和第四项不收")
	var book := CommissionBook.new()
	for f in THREE:
		book.rep[f] = THREE[f]
	for row in [[[], 0], [[&"legion"], 15], [[&"legion", &"society"], 45], [[&"society", &"legion"], 45], [[&"growers", &"legion", &"society"], 105],
			[[&"greylamp"], 0], [[&"greylamp", &"legion"], 15], [[&"legion", &"greylamp", &"society"], 45]]:
		t.eq(Specialties.quote(book, _ids(row[0])), row[1], str(row[0]))
	for row in [[9, false], [10, true], [24, true], [25, true]]:
		book.rep["envoy"] = row[0]
		t.eq(Specialties.refuse(book, [{"faction": "envoy"}]) == "", row[1], "声望 %d" % row[0])
	t.check(Specialties.refuse(book, [{"faction": "legion"}, {"faction": "legion"}]) != "", "同一方两次")
	t.check(Specialties.refuse(book, [{"faction": "legion"}, {"faction": "society"}, {"faction": "growers"}, {"faction": "envoy"}]) != "", "第四项")
	t.check(Specialties.refuse(book, [{"faction": "nobody"}]) != "", "没有这一方")
	book.trials["greylamp"] = true
	t.check(Specialties.refuse(book, [{"faction": "greylamp"}]) != "", "试用过了")


static func frame_choose(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 出征页：雇三项、退一项、第四项挡下、钱差 1 金点不上，可带金币让出雇佣费")
	var game = F._game(root, THREE)
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	t.eq([setup.hire_fee(), setup.cash_cap(), setup.can_depart() != UiText.t("spec.poor")], [0, 200, true], "一项不雇")
	setup.set_carry_funds(200)
	setup.open_bar(setup.BAR_SPECIALTY)
	for id: String in ["legion", "society", "growers"]:
		(setup._spec_picker.find_child("Spec_" + id, true, false).find_child("Key", true, false) as Button).pressed.emit()
	t.eq([setup.hired_ids(), setup.hire_fee(), setup.cash_cap(), setup.carry_funds], [_ids([&"legion", &"society", &"growers"]), 105, 95, 95], "三项 105 金")
	t.eq([(setup._spec_picker.find_child("Total", true, false) as CoinLabel).amount, setup._spec_picker.find_child("Next", true, false) == null], [105, true], "写着总价，满了不写下一项")
	t.check((setup._spec_picker.find_child("Spec_cartographers", true, false).find_child("Key", true, false) as Button).disabled, "第四项灰着")
	t.check(not setup.hire(&"cartographers") and setup.hired_ids().size() == 3, "也雇不上")
	(setup._spec_picker.find_child("Spec_legion", true, false).find_child("Key", true, false) as Button).pressed.emit()
	t.eq([setup.hired_ids(), setup.hire_fee()], [_ids([&"society", &"growers"]), 45], "再点一下退掉，重新报价")
	t.check(setup.hire(&"greylamp"), "试用也占名额")
	t.eq([setup.hired_ids().size(), setup.hire_fee()], [3, 45], "试用不收钱")
	setup.unhire()
	for row in [[14, 0], [15, 1], [44, 1], [45, 2], [104, 2], [105, 3]]:
		flow.meta.funds = row[0]
		var n := 0
		for id: StringName in [&"legion", &"society", &"growers"]:
			n += 1 if setup.hire(id) else 0
		t.eq(n, row[1], "%d 金雇得起 %d 项" % row)
		setup.unhire()
	flow.meta.funds = 105
	for id: StringName in [&"legion", &"society", &"growers"]:
		setup.hire(id)
	flow.meta.funds = 104
	t.check(setup._spec_block() == UiText.t("spec.poor") and setup.can_depart() != "", "雇好以后钱少了：不能出发")
	t.eq([flow.meta.funds, flow.meta.commissions.trials, flow.meta.commissions.last_hires], [104, {}, []], "没出发：什么都没扣")
	F._close(game)


static func frame_refused(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 有一项雇不了：整趟不出发，不扣钱、不用掉试用")
	var game = F._game(root, THREE)
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	for bad: Array in [[{"faction": "greylamp"}, {"faction": "envoy"}], [{"faction": "greylamp"}, {"faction": "legion"}, {"faction": "society"}, {"faction": "growers"}],
			[{"faction": "greylamp"}, {"faction": "legion"}, {"faction": "pantheon"}]]:
		flow.hires.assign(bad)
		t.check(flow.begin(setup.chapter(), null, 5, [] as Array[int], setup.character()) == null and flow.specialty_why != "", "不出发：%s" % flow.specialty_why)
	flow.meta.funds = 44
	flow.hires.assign([{"faction": "greylamp"}, {"faction": "legion"}, {"faction": "society"}])
	t.check(flow.begin(setup.chapter(), null, 5, [] as Array[int], setup.character()) == null, "差 1 金")
	t.eq([flow.specialty_why, flow.meta.funds, flow.meta.commissions.trials, flow.run], [UiText.t("spec.poor"), 44, {}, null], "说明原因，原样")
	F._close(game)


## 三项一起走完一趟；[param order] = 选的先后。返回带回来的东西（id → 件数）
static func _trip(t: TestCase, root: Window, order: Array, extracted: bool) -> Dictionary:
	var game = F._game(root, THREE)
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	for id: StringName in order:
		t.check(setup.hire(id), "雇 %s" % id)
	setup.set_carry_funds(50)
	var run: RunState = F._depart(t, game, setup)
	t.eq([flow.meta.funds, run.wallet.balance], [200 - 105 - 50, 50], "扣 105 金一次，带的 50 金另算")
	t.eq(Specialties.ids_of(flow.meta.commissions.last_hires), _ids(order), "记着上回雇的")
	t.eq(SpecialtyModule.of(run).slots.map(func(s: SpecialtySlot) -> bool: return s.started), [true, true, true], "三项都开局了")
	flow.hires.assign([{"faction": "legion"}])
	setup.depart()
	t.eq(flow.meta.funds, 45, "再点一次出发：不再扣")
	F2._put(run, &"fire_crystal_low", "departure")
	F2._put(run, &"cabbage", "search", false)
	F2._put(run, &"fire_crystal_low", "search", false)
	var ore := F2._put(run, &"iron_ore", "search", false)
	F2._put(run, &"iron_ore", "loot", false)
	t.not_null(ore, "放得下")
	var mod := SpecialtyModule.of(run)
	t.eq(SpecialtyModule.extras(run).size(), 2, "捡到的一枚晶石、一棵菜各多一件，带来的那枚不算")
	var acts := mod.actions(ore)
	t.check(acts.size() == 1 and String((acts[0]["run"] as Callable).call()) != "", "矿石打成一捆")
	var more := SpecialtyModule.extras(run).map(func(i: ItemInstance) -> StringName: return i.def.id)
	t.eq(more.size(), 2, "打捆后奖励一样")
	t.eq(mod.rows().size(), 2, "状态里两项各写各的")
	t.check(mod.rows().all(func(line: Dictionary) -> bool: return String(line["side"]) == UiText.t("spec.extra_side") % 1), "各多 1 件")
	# 存了再接着玩
	flow.save()
	var funds := flow.meta.funds
	t.check(flow.continue_run(), "接着玩")
	run = flow.run
	mod = SpecialtyModule.of(run)
	t.eq([Specialties.ids_of(_rows(mod)), flow.meta.funds], [_ids(order), funds], "三项都在，不再扣钱")
	t.eq(SpecialtyModule.extras(run).map(func(i: ItemInstance) -> StringName: return i.def.id), more, "奖励不重抽")
	var r := F._end(t, game, extracted)
	var got := {}
	for i: ItemInstance in r.carried:
		if i.def.has_tag(&"crystal") or i.def.id in [&"cabbage", &"iron_ore", &"legion_toolbox"]:
			got[i.def.id] = int(got.get(i.def.id, 0)) + i.stack_count()
	flow.finish_result()
	t.eq(flow.meta.funds, 45 + (50 if extracted else 0), "撤离带回现金，雇佣费不退")
	F._close(game)
	return got


static func _rows(mod: SpecialtyModule) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in mod.slots:
		out.append(s.to_dict())
	return out


static func frame_trip(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 随队工匠 + 标本研究 + 采种人走一趟：撤离各发各的，换个先后结果一样，战败没有")
	var a := _trip(t, root, [&"legion", &"society", &"growers"], true)
	t.eq([a.get(&"cabbage"), a.get(&"iron_ore"), a.get(&"legion_toolbox")], [2, 2, null], "菜 1+1，矿石拆开还原，没有空捆")
	t.eq(a.values().reduce(func(s: int, n: int) -> int: return s + n, 0), 7, "晶石 2 枚加 1 枚")
	t.eq(_trip(t, root, [&"growers", &"society", &"legion"], true), a, "换个先后")
	t.eq(_trip(t, root, [&"society", &"legion", &"growers"], false), {}, "战败")


static func frame_bundled(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 捆里的先拆开再按来历发奖；采种人、标本研究没雇就不发")
	var game = F._game(root, THREE)
	var setup = F._setup(game)
	for id: StringName in [&"legion", &"society"]:
		setup.hire(id)
	var run: RunState = F._depart(t, game, setup)
	var pair: Array[ItemInstance] = [F2._put(run, &"fire_crystal_low", "search"), F2._put(run, &"fire_crystal_low", "departure", false)]
	F2._put(run, &"cabbage", "search", false)
	var plain := SpecialtyModule.extras(run).map(func(i: ItemInstance) -> StringName: return i.def.id)
	t.eq(plain.size(), 1, "只有捡到的那枚晶石；菜没人管")
	var box := LoanCase.make(run.items.get_def(&"legion_toolbox"))
	t.check(run.board.try_add(box, true) and LoanCase.fill(box, pair, run.board), "两枚晶石进捆")
	t.eq(SpecialtyModule.extras(run).map(func(i: ItemInstance) -> StringName: return i.def.id), plain, "捆着也发，一样的那枚")
	F._close(game)


static func frame_old_run(t: TestCase, root: Window) -> void:
	t.begin("FACTION-HIRE · 旧存档：一局一项的转成一份，进度原样，不补扣；局外记的上回那项也认")
	var game = F._game(root, THREE)
	var flow: GameFlow = game.flow
	var setup = F._setup(game)
	setup.hire(&"cartographers")
	var run: RunState = F._depart(t, game, setup)
	var d: Dictionary = JSON.parse_string(RunSave.to_text(run))
	var was := SpecialtyModule.of(run).slots[0]
	was.data["first_search"] = 7
	var found := _old(d, was.to_dict())
	t.check(found, "改成旧写法")
	var back := RunSave.from_text(JSON.stringify(d), flow.items, flow.enemies, flow.sets)
	var mod := SpecialtyModule.of(back)
	t.eq(mod.slots.size(), 1, "一份")
	t.eq(mod.slots[0].to_dict(), was.to_dict(), "挑的、用过的点、指过的路都在")
	back.dispose()
	var book := CommissionBook.from_dict({"last_specialty": {"faction": "hunters", "pick": "flame_wolf"}})
	t.eq(book.last_hires, [{"faction": "hunters", "pick": "flame_wolf"}], "上回那项")
	t.eq(CommissionBook.from_dict(JSON.parse_string(JSON.stringify(book.to_dict()))).last_hires, book.last_hires, "新写法存读")
	F._close(game)


## 把存档里的 `modules.specialty` 换成旧写法
static func _old(d: Dictionary, row: Dictionary) -> bool:
	for k: Variant in d:
		if k == "modules" and d[k] is Dictionary and d[k].has("specialty"):
			d[k]["specialty"] = row
			return true
		if d[k] is Dictionary and _old(d[k], row):
			return true
	return false


static func run_second_map(t: TestCase) -> void:
	t.begin("FACTION-HIRE · 接着走第二张图：几项都带过去，认着旧图的清掉")
	var a := {"specialty": {"slots": [
		{"faction": "cartographers", "pick": "", "started": true, "data": {"first_search": 7}, "hints": [{"kind": "rest", "to": 3}]},
		{"faction": "pantheon", "pick": "", "started": true, "data": {"blessed": [4]}, "hints": []}]}}
	var d := {}
	LinkedTrip._mix_modules(a, d)
	var m := SpecialtyModule.new()
	m.restore(d["specialty"])
	t.eq(m.slots.map(func(s: SpecialtySlot) -> Array: return [s.faction, s.started, s.data, s.hints]), [[&"cartographers", true, {"first_search": -1}, []], [&"pantheon", true, {}, []]], "两项")
	t.eq(int(a["specialty"]["slots"][0]["data"]["first_search"]), 7, "旧图那份没动")


static func frame_latest_route(t: TestCase, root: Window) -> void:
	t.begin("清单 188 · 同雇勘探员和随行救护：问哪儿就说哪儿，和雇的先后无关；两项指着同一处也照说")
	for order: Array in [[&"cartographers", &"greylamp"], [&"greylamp", &"cartographers"]]:
		for kind: StringName in [&"extract", &"rest"]:
			var game = F._game(root, {"cartographers": 25, "greylamp": 25})
			var setup = F._setup(game)
			for id: StringName in order:
				t.check(setup.hire(id, kind if id == &"cartographers" and kind == &"rest" else &""), "雇 %s" % id)
			var run: RunState = F._depart(t, game, setup)
			var node := run.map.get_node(T4._rests(run)[0])
			run.travel.current_id = node.id
			var got: Dictionary = Specialties.effect_of(&"greylamp").help(run, node, kind)
			t.eq([got.get("kind"), SpecialtyModule.of(run).latest(), game.base()._route_said], [String(kind), got, got], "%s，问 %s" % [order, kind])
			var said: Dictionary = game.base()._route_said
			SpecialtyModule.of(run)._on_moved(MoveIntent.step(node.id, node.id, 1), false)
			t.eq(game.base()._route_said, said, "只是走了一步，不再说一遍")
			F._close(game)
