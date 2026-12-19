## MOD-98 出发失败后保留食堂备饭（[Mod98Meal] [Mod98Run]），在真实 GameFlow、真实食堂与真实出发（begin）上：
## 有饭、空饭、照格摆、教学章、设施未开、报价后换格、关项、出发失败、换趟回执、重读重试；
## 锅、上次吃饭、开过饭标记与本趟效果和原出发逐项一致，无饭照常出发。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const Support := preload("res://tests/run/flow_support.gd")
const C355 := preload("res://tests/meta/test_canteen_355.gd")
const M := preload("res://core/run/mod_98/mod98_meal.gd")
const PREFIX := "mod98_"


static func _flow(c: TestSupport.Content, tag: String, open: bool = true) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.meta.funds = 1000
	if open:
		C355._open(f)
	return f


static func _new(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	return inst


static func _kit(c: TestSupport.Content) -> LoadoutDef:
	for l in c.loadouts:
		if l.id == &"standard":
			return l
	return c.loadouts[0] if not c.loadouts.is_empty() else LoadoutDef.new()


static func _sorted(a: Array) -> Array:
	var out := a.duplicate(true)
	out.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return JSON.stringify(x) < JSON.stringify(y))
	return out


## 食堂里与出发吃饭相关的读数（摆法按内容排序：读回后放置顺序号会变）
static func _canteen(f: GameFlow) -> String:
	var c := f.meta.canteen
	var last := c.last.duplicate(true)
	if last.has("cells"):
		last["cells"] = _sorted(last["cells"])
	return JSON.stringify({"pot": _sorted(Canteen.layout_of(c.pot)), "store": _sorted(Canteen.layout_of(c.store)), "active": c.active, "eaten": c.eaten, "last": last})


static func _fill(f: GameFlow, pot: Array, store: Array = []) -> void:
	for id in pot:
		f.meta.canteen.pot.try_add(_new(f, StringName(id)), true)
	for id in store:
		f.meta.canteen.store.try_add(_new(f, StringName(id)), true)


static func on() -> Dictionary:
	return K.snapshot({})


## 原出发（A）与候选（B）同样摆好，A 照原 begin，B 先报单、begin 后把食堂还原成出发前再按回执执行：两边食堂与本趟效果一致
static func _pair(t: TestCase, c: TestSupport.Content, tag: String, setup: Callable, label: String) -> void:
	ItemInstance.reset_uid_counter()
	var a := _flow(c, tag + "a")
	setup.call(a)
	var run_a := a.begin(c.chapter, _kit(c), 3)
	ItemInstance.reset_uid_counter()
	var b := _flow(c, tag + "b")
	setup.call(b)
	var ticket := M.quote(b, on(), c.chapter, "S1#1")
	var before := b.meta.canteen.to_dict()
	var run_b := b.begin(c.chapter, _kit(c), 3)
	b.meta.canteen = Canteen.from_dict(JSON.parse_string(JSON.stringify(before)), b.items)
	var done := M.commit(b, on(), c.chapter, M.fresh_book(), ticket, M.receipt_of(run_b, "S1#1"))
	t.eq([run_a != null, run_b != null, done["ok"]], [true, true, true], "%s：两边都出发了，候选执行一次" % label)
	t.eq(_canteen(b), _canteen(a), "%s：锅、仓库、上次吃饭、开过饭标记与原出发一致" % label)
	t.eq(JSON.stringify(ticket["meal"]), JSON.stringify(MealModule.of(run_a).meal), "%s：本趟效果与原出发带进局的那一锅一致" % label)
	Support.cleanup(PREFIX + tag + "a")
	Support.cleanup(PREFIX + tag + "b")


static func run_parity(t: TestCase) -> void:
	t.begin("MOD-98 · 有饭、空饭、照格摆：按回执执行一次，与原出发逐项一致；无饭照常出发")
	var c := TestSupport.load_content("free_mode")
	_pair(t, c, "meal", func(f: GameFlow) -> void:
		_fill(f, ["black_bean", "sour_wheat"])
		f.meta.canteen.eat(), "有饭（开过饭）")
	_pair(t, c, "empty", func(f: GameFlow) -> void:
		f.meta.canteen.last = {"kind": Canteen.LAST_FREE, "name": "", "cells": [{"id": "black_bean", "x": 0, "y": 0, "rot": 0}]}, "空饭（上次吃饭清掉）")
	_pair(t, c, "cells", func(f: GameFlow) -> void:
		_fill(f, [], ["black_bean", "sour_wheat"])
		f.meal_mode = GameFlow.MEAL_CELLS
		f.meal_cells = [{"id": "black_bean", "x": 0, "y": 0, "rot": 0}, {"id": "sour_wheat", "x": 2, "y": 0, "rot": 0}], "照格摆（出发时从仓库摆锅再吃）")


static func run_keep(t: TestCase) -> void:
	t.begin("MOD-98 · 出发失败、取消、换趟回执：食堂一格不动，备饭留着；之后成功的那一次照常执行")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "keep")
	_fill(f, ["black_bean"])
	f.meta.canteen.eat()
	var keep := _canteen(f)
	var ticket := M.quote(f, on(), c.chapter, "S1#1")
	t.eq([ticket["has_meal"], ticket["ops"]], [true, ["record_eaten", "clear_pot"]], "单子：吃、记、清锅")
	var fail := f.begin(c.chapter, _kit(c), 3, [] as Array[int], null, [], null, &"", 0, -1, 0, 99999999)
	t.is_null(fail, "收费预设付不起：原出发失败")
	t.eq(_canteen(f), keep, "原出发失败本身不动食堂")
	var r := M.commit(f, on(), c.chapter, M.fresh_book(), ticket, M.receipt_of(fail, "S1#1"))
	t.eq([r["ok"], r["why"], _canteen(f), r["book"]["trips"]], [false, M.X_FAILED, keep, {}], "失败回执：不执行，备饭留着，不记账")
	var other := M.commit(f, on(), c.chapter, M.fresh_book(), ticket, {"ok": true, "trip": "S1#2"})
	t.eq([other["why"], _canteen(f)], [M.X_TRIP, keep], "别的趟的回执：不执行")
	t.eq(M.verify(f, on(), c.chapter, ticket), M.X_OK, "取消（没有回执）：单子仍对，什么也没动")
	var ok := M.commit(f, on(), c.chapter, r["book"], ticket, {"ok": true, "trip": "S1#1"})
	t.eq([ok["ok"], f.meta.canteen.pot.item_count(), f.meta.canteen.eaten, String(f.meta.canteen.last.get("kind", ""))], [true, 0, false, Canteen.LAST_FREE], "之后成功：照单吃掉")
	Support.cleanup(PREFIX + "keep")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-98 · 报价后换格、设施关、关项、教学章：换格拒绝不动；关项、设施未开、教学都不吃也照常出发")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	_fill(f, ["black_bean", "sour_wheat"])
	var ticket := M.quote(f, on(), c.chapter, "S1#1")
	var bean := f.meta.canteen.pot.items()[0] as ItemInstance
	f.meta.canteen.pot.remove(bean.uid)
	t.check(f.meta.canteen.pot.place(bean, Vector2i(3, 3), 0), "报价后把一样挪了格")
	var moved := _canteen(f)
	t.eq(M.verify(f, on(), c.chapter, ticket), M.X_STALE, "复核：单子过期")
	var r := M.commit(f, on(), c.chapter, M.fresh_book(), ticket, {"ok": true, "trip": "S1#1"})
	t.eq([r["why"], _canteen(f)], [M.X_STALE, moved], "过期单：不执行，锅照玩家摆的留着")
	var again := M.quote(f, on(), c.chapter, "S1#1")
	t.eq(M.commit(f, on(), c.chapter, M.fresh_book(), again, {"ok": true, "trip": "S1#1"})["ok"], true, "重新报单再执行：成了")
	var off_snap := K.snapshot({K.CANTEEN_EAT: false})
	ItemInstance.reset_uid_counter()
	var g := _flow(c, "off")
	_fill(g, ["black_bean"])
	g.meta.canteen.last = {"kind": Canteen.LAST_FREE, "name": "", "cells": [{"id": "sour_wheat", "x": 0, "y": 0, "rot": 0}]}
	var keep := _canteen(g)
	var tk := M.quote(g, off_snap, c.chapter, "S1#1")
	var done := M.commit(g, off_snap, c.chapter, M.fresh_book(), tk, {"ok": true, "trip": "S1#1"})
	t.eq([tk["why"], tk["ops"], done["ok"], _canteen(g)], [K.why(off_snap, K.CANTEEN_EAT), [], true, keep], "关项：操作单空，出发照常，锅与上次吃饭不动")
	ItemInstance.reset_uid_counter()
	var h := _flow(c, "closed", false)
	_fill(h, ["black_bean"])
	var hk := _canteen(h)
	var tc := M.quote(h, on(), c.chapter, "S1#1")
	t.eq([h.canteen_open(), tc["has_meal"], tc["ops"], M.commit(h, on(), c.chapter, M.fresh_book(), tc, {"ok": true, "trip": "S1#1"})["ok"], _canteen(h)],
		[false, false, [], true, hk], "设施未开：不吃、不清，照常出发")
	var tut := c.chapter.duplicate(false) as ChapterDef
	tut.hidden_by_unlock = &"mod98_tutorial_probe"
	f.chapters.append(tut)
	_fill(f, ["black_bean"])
	f.meta.canteen.last = {"kind": Canteen.LAST_FREE, "name": "", "cells": [{"id": "sour_wheat", "x": 0, "y": 0, "rot": 0}]}
	var fk := _canteen(f)
	var tt := M.quote(f, on(), tut, "S1#9")
	t.eq([tt["tutorial"], tt["has_meal"], tt["ops"], M.commit(f, on(), tut, M.fresh_book(), tt, {"ok": true, "trip": "S1#9"})["ok"], _canteen(f)],
		[true, false, [], true, fk], "教学章：不吃、不动上次吃饭")
	for p in ["stale", "off", "closed"]:
		Support.cleanup(PREFIX + p)


static func run_retry(t: TestCase) -> void:
	t.begin("MOD-98 · 按趟只执行一次：重读两轮后同趟重试不再清锅；失败后重读再成功只执行一次")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "retry")
	_fill(f, ["black_bean"])
	var ticket := M.quote(f, on(), c.chapter, "S1#1")
	var failed := M.commit(f, on(), c.chapter, M.fresh_book(), ticket, {"ok": false, "trip": "S1#1"})
	var book: Dictionary = Mod98Run.restore(JSON.parse_string(JSON.stringify(Mod98Run.save(failed["book"]))))
	var ok := M.commit(f, on(), c.chapter, book, ticket, {"ok": true, "trip": "S1#1"})
	t.eq([failed["why"], ok["ok"], f.meta.canteen.pot.item_count()], [M.X_FAILED, true, 0], "失败 → 重读 → 成功：执行一次")
	book = ok["book"]
	for i in 2:
		book = Mod98Run.restore(JSON.parse_string(JSON.stringify(Mod98Run.save(book))))
	_fill(f, ["sour_wheat"])
	var keep := _canteen(f)
	var re := M.commit(f, on(), c.chapter, book, ticket, {"ok": true, "trip": "S1#1"})
	t.eq([re["ok"], re["why"], re["ops"], _canteen(f)], [false, M.X_DONE, ["record_eaten", "clear_pot"], keep], "两轮重读后同趟重试：done，新放进锅的不被吃")
	t.eq(Mod98Run.restore({}), M.fresh_book(), "旧档：空账本")
	Support.cleanup(PREFIX + "retry")
