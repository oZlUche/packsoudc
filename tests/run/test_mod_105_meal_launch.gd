## MOD-105 备饭与出发共用一次提交（[Mod105Launch] [Mod105Run]），真实 GameFlow 与真实食堂，可控出发回调（不改正式 begin）：
## 与原出发对照；预检后换格、出发回调前后改开关或锅、接收方不可用、出发失败、换趟回执、写盘失败后读回；
## 同号重放、同趟异饭、两轮存读；不白吃、不丢饭、不重复消耗。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const T98 := preload("res://tests/run/test_mod_98_meal_depart.gd")
const Support := preload("res://tests/run/flow_support.gd")
const L := preload("res://core/run/mod_105/mod105_launch.gd")
const Run := preload("res://core/run/mod_105/mod105_run.gd")
const PREFIX := "mod105_"
const SAVE := "slot1"


## 可控出发方：记下收到的效果，撤回时清掉
class Recv:
	var ok := true
	var is_ready := true
	var trip := ""
	var effect: Dictionary = {}
	var departs := 0
	var revokes := 0
	var during: Callable = Callable()

	func api() -> Dictionary:
		return {"ready": func(_t: Dictionary) -> bool: return is_ready,
			"depart": func(e: Dictionary, tk: Dictionary) -> Dictionary: return _depart(e, tk),
			"revoke": func(_e: Dictionary, _t: Dictionary) -> void:
				revokes += 1
				effect = {}}

	func _depart(e: Dictionary, tk: Dictionary) -> Dictionary:
		departs += 1
		if during.is_valid():
			during.call()
		if not ok:
			return {"ok": false, "trip": String(tk["trip"])}
		effect = e.duplicate(true)
		return {"ok": true, "trip": trip if trip != "" else String(tk["trip"])}


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	return T98._flow(c, tag)


static func _meal(f: GameFlow) -> void:
	T98._fill(f, ["black_bean", "sour_wheat"])
	f.meta.canteen.eat()


static func on() -> Dictionary:
	return K.snapshot({})



static func run_parity(t: TestCase) -> void:
	t.begin("MOD-105 · 有饭、空饭、照格摆：一次提交后食堂与本趟效果和原出发一致")
	var c := TestSupport.load_content("free_mode")
	var setups := [
		["meal", func(f: GameFlow) -> void: _meal(f)],
		["empty", func(f: GameFlow) -> void:
			f.meta.canteen.last = {"kind": Canteen.LAST_FREE, "name": "", "cells": [{"id": "black_bean", "x": 0, "y": 0, "rot": 0}]}],
		["cells", func(f: GameFlow) -> void:
			T98._fill(f, [], ["black_bean", "sour_wheat"])
			f.meal_mode = GameFlow.MEAL_CELLS
			f.meal_cells = [{"id": "black_bean", "x": 0, "y": 0, "rot": 0}, {"id": "sour_wheat", "x": 2, "y": 0, "rot": 0}]],
	]
	for s in setups:
		ItemInstance.reset_uid_counter()
		var a := _flow(c, s[0] + "a")
		(s[1] as Callable).call(a)
		var run_a := a.begin(c.chapter, T98._kit(c), 3)
		ItemInstance.reset_uid_counter()
		var b := _flow(c, s[0] + "b")
		(s[1] as Callable).call(b)
		var recv := Recv.new()
		var ticket := L.quote(b, on(), c.chapter, SAVE, "S1#1")
		var r := L.launch(b, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api(), func() -> bool: return true)
		t.eq([run_a != null, r["ok"], recv.departs], [true, true, 1], "%s: both departed once" % s[0])
		t.eq(T98._canteen(b), T98._canteen(a), "%s: pot, store, last, eaten same as begin" % s[0])
		t.eq(JSON.stringify(recv.effect), JSON.stringify(MealModule.of(run_a).meal), "%s: effect in run same as begin" % s[0])
		Support.cleanup(PREFIX + s[0] + "a")
		Support.cleanup(PREFIX + s[0] + "b")


static func run_once_and_replay(t: TestCase) -> void:
	t.begin("MOD-105 · 同号重放回原结果，同趟换一份饭拒绝，不重复消耗")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "once")
	_meal(f)
	var recv := Recv.new()
	var ticket := L.quote(f, on(), c.chapter, SAVE, "S1#1")
	var r := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r["ok"], f.meta.canteen.pot.item_count(), int(r["receipt"]["meal"]) > 0], [true, 0, true], "ate once, default writer saved")
	var after := T98._canteen(f)
	var again := L.launch(f, on(), c.chapter, SAVE, r["book"], ticket, recv.api())
	t.eq([again["ok"], again["why"], recv.departs, T98._canteen(f)], [false, L.X_DONE, 1, after], "replay: original receipt, no second depart")
	t.eq(again["receipt"], r["receipt"], "replay returns the same receipt")
	T98._fill(f, ["black_bean"])
	var other := L.quote(f, on(), c.chapter, SAVE, "S1#1")
	t.check(String(other["req"]) != String(ticket["req"]), "other meal: other request id")
	var x := L.launch(f, on(), c.chapter, SAVE, r["book"], other, recv.api())
	t.eq([x["why"], f.meta.canteen.pot.item_count(), recv.departs], [L.X_TRIP_TAKEN, 1, 1], "same trip other meal: refused, pot kept")
	var y := L.launch(f, on(), c.chapter, "slot2", r["book"], L.quote(f, on(), c.chapter, SAVE, "S1#2"), recv.api())
	t.eq(y["why"], L.X_SAVE, "ticket of another save refused")
	Support.cleanup(PREFIX + "once")


static func run_stale_and_switch(t: TestCase) -> void:
	t.begin("MOD-105 · 预检后换格、出发前后改开关或锅：拒绝，原料留着，效果撤回")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "stale")
	_meal(f)
	var keep := T98._canteen(f)
	var ticket := L.quote(f, on(), c.chapter, SAVE, "S1#1")
	var moved := f.meta.canteen.pot.items()[0] as ItemInstance
	f.meta.canteen.pot.remove(moved.uid)
	var recv := Recv.new()
	var r := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r["why"], recv.departs], [L.X_STALE, 0], "cell changed after quote: stale, no depart")
	f.meta.canteen.pot.try_add(moved, true)
	t.eq(T98._canteen(f), keep, "pot back")
	var off := K.snapshot({K.CANTEEN_EAT: false})
	var r2 := L.launch(f, off, c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r2["why"], recv.departs, T98._canteen(f)], [L.X_STALE, 0, keep], "switch off before depart: stale")
	ticket = L.quote(f, on(), c.chapter, SAVE, "S1#1")
	t.eq(L.verify_ok(f, on(), c.chapter, ticket), true, "requote after pot restored")
	recv.during = func() -> void: f.meta.canteen.pot.try_add(T98._new(f, &"black_bean"), true)
	var r3 := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r3["why"], recv.departs, recv.revokes, recv.effect], [L.X_STALE, 1, 1, {}], "pot changed during depart: revoked")
	t.eq(f.meta.canteen.pot.item_count(), 3, "nothing eaten")
	Support.cleanup(PREFIX + "stale")


static func run_receiver_and_hungry(t: TestCase) -> void:
	t.begin("MOD-105 · 接收方不可用、出发失败、换趟回执：原料留着；可重新报价或空腹出发")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "recv")
	_meal(f)
	var keep := T98._canteen(f)
	var ticket := L.quote(f, on(), c.chapter, SAVE, "S1#1")
	var recv := Recv.new()
	recv.is_ready = false
	var r := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r["why"], recv.departs, T98._canteen(f)], [L.X_RECEIVER, 0, keep], "receiver not ready: kept")
	t.eq(L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, {})["why"], L.X_RECEIVER, "no receiver")
	recv.is_ready = true
	recv.ok = false
	var r2 := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r2["why"], recv.effect, T98._canteen(f)], [L.X_FAILED, {}, keep], "depart failed: kept, no effect")
	recv.ok = true
	recv.trip = "S1#9"
	var r3 := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api())
	t.eq([r3["why"], recv.revokes, recv.effect, T98._canteen(f)], [L.X_TRIP, 1, {}, keep], "other trip receipt: revoked, kept")
	recv.trip = ""
	var hungry := L.quote(f, on(), c.chapter, SAVE, "S1#1", true)
	var h := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), hungry, recv.api())
	t.eq([h["ok"], recv.effect, h["ops"]], [true, {}, ["clear_last"]], "hungry: departs with no effect")
	t.eq([f.meta.canteen.pot.item_count(), f.meta.canteen.eaten, f.meta.canteen.last], [2, true, {}], "hungry: pot kept, last cleared")
	var requote := L.quote(f, on(), c.chapter, SAVE, "S1#2")
	t.eq(L.launch(f, on(), c.chapter, SAVE, h["book"], requote, recv.api())["ok"], true, "next trip: eats the kept pot")
	Support.cleanup(PREFIX + "recv")


static func run_short(t: TestCase) -> void:
	t.begin("MOD-105 · 照格摆缺料：与原出发一致（摆得上的照吃），回执记缺格数")
	var c := TestSupport.load_content("free_mode")
	var setup := func(f: GameFlow) -> void:
		T98._fill(f, [], ["black_bean"])
		f.meal_mode = GameFlow.MEAL_CELLS
		f.meal_cells = [{"id": "black_bean", "x": 0, "y": 0, "rot": 0}, {"id": "sour_wheat", "x": 2, "y": 0, "rot": 0}]
	ItemInstance.reset_uid_counter()
	var a := _flow(c, "shorta")
	setup.call(a)
	var run_a := a.begin(c.chapter, T98._kit(c), 3)
	ItemInstance.reset_uid_counter()
	var b := _flow(c, "shortb")
	setup.call(b)
	var recv := Recv.new()
	var ticket := L.quote(b, on(), c.chapter, SAVE, "S1#1")
	var r := L.launch(b, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api(), func() -> bool: return true)
	t.eq([run_a != null, r["ok"]], [true, true], "both departed")
	t.eq(T98._canteen(b), T98._canteen(a), "short cells: canteen same as begin")
	t.eq(JSON.stringify(recv.effect), JSON.stringify(MealModule.of(run_a).meal if MealModule.of(run_a) != null else {}), "effect same as begin")
	t.eq(int(r["receipt"]["gaps"]), 1 if bool(ticket["has_meal"]) else 0, "receipt counts the missing cell")
	Support.cleanup(PREFIX + "shorta")
	Support.cleanup(PREFIX + "shortb")


static func run_write_fail_and_reload(t: TestCase) -> void:
	t.begin("MOD-105 · 写盘失败：食堂退回、效果撤回；两轮存读后重试只吃一次")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "write")
	_meal(f)
	var keep := T98._canteen(f)
	var ticket := L.quote(f, on(), c.chapter, SAVE, "S1#1")
	var recv := Recv.new()
	var r := L.launch(f, on(), c.chapter, SAVE, L.fresh_book(), ticket, recv.api(), func() -> bool: return false)
	t.eq([r["why"], recv.revokes, recv.effect, T98._canteen(f), r["book"]["reqs"]], [L.X_WRITE, 1, {}, keep, {}], "write failed: rolled back")
	var book: Dictionary = r["book"]
	for i in 2:
		var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		f.meta = m
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
		t.eq(T98._canteen(f), keep, "after load %d: pot kept" % i)
	var ok := L.launch(f, on(), c.chapter, SAVE, book, ticket, recv.api(), func() -> bool: return true)
	t.eq([ok["ok"], f.meta.canteen.pot.item_count(), recv.departs], [true, 0, 2], "retry: eaten once")
	book = ok["book"]
	for i in 2:
		book = Run.restore(JSON.parse_string(JSON.stringify(Run.save(book))))
		var m := MetaState.from_dict(JSON.parse_string(JSON.stringify(f.meta.to_dict())), f.items, f.meta.rules, f.tech_defs)
		f.meta = m
		var again := L.launch(f, on(), c.chapter, SAVE, book, ticket, recv.api())
		t.eq([again["why"], recv.departs, f.meta.canteen.pot.item_count()], [L.X_DONE, 2, 0], "after load %d: replay, no second meal" % i)
	t.eq(Run.restore({}), L.fresh_book(), "old save: empty book")
	t.eq(Run.restore({"mod105": {"reqs": 3}}), L.fresh_book(), "bad book: empty")
	Support.cleanup(PREFIX + "write")
