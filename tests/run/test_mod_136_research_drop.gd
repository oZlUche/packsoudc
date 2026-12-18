## MOD-136：科技上交区的拖入移交与退件（真 GameFlow、真科技表、真 TechService.deposit）。
## 用「搬运」hauling：1 级 → 2 级要兽皮 ×1、绳卷 ×2、700 币（前置 endurance 先记 1 级）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_136/mod136_research_drop.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod136_"
const TECH := &"hauling"


static func _flow(c: TestSupport.Content, tag: String) -> GameFlow:
	var f := Support.flow(c, PREFIX + tag)
	Support.pass_tutorials(f)
	f.tech_defs = GameFlow.load_techs()
	f.meta.funds = 1000
	f.meta.tech_levels["endurance"] = 1
	f.meta.tech_levels[String(TECH)] = 1
	return f


static func _add(f: GameFlow, id: StringName) -> ItemInstance:
	var inst := ItemInstance.create(f.items.get_def(id), 0)
	inst.uid = f.meta.allocate_uid()
	f.meta.warehouse.try_add(inst, true)
	return inst


static func _g(f: GameFlow, cfg: Dictionary = {}) -> Mod136ResearchDrop:
	return Q.new(H.new(f, K.snapshot(cfg)))


static func _spot(f: GameFlow, uid: int) -> Array:
	var inst := f.meta.warehouse.get_item(uid)
	return [f.meta.warehouse.page_of(uid), inst.origin, inst.rotation] if inst != null else []


static func _dep(f: GameFlow, id: StringName) -> int:
	return TechService.deposited(f.meta, TECH, id)


static func run_lift_and_drop(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "drop")
	var r1 := _add(f, &"rope_coil")
	var r2 := _add(f, &"rope_coil")
	var g := _g(f)
	var n0 := f.meta.warehouse.item_count()
	var lv0: Dictionary = f.meta.tech_levels.duplicate()
	t.eq(String(g.quote(TECH)["why"]), Q.X_EMPTY, "nothing in hand: no quote")
	t.check(bool(g.lift(r1.uid)["ok"]) and g.holding() == r1.uid, "lift rope 1")
	t.check(not f.meta.warehouse.has_item(r1.uid) and f.meta.warehouse.item_count() == n0 - 1, "rope 1 left the warehouse")
	t.eq(_dep(f, &"rope_coil"), 0, "held is not given")
	t.eq(String(g.lift(r2.uid)["why"]), Q.X_BUSY, "one in hand at a time")
	var q := g.quote(TECH)
	t.check(bool(q["ok"]) and int(q["ticket"]["need"]) == 2 and int(q["ticket"]["dep"]) == 0, "ticket: need 2, given 0")
	var a := g.drop(q["ticket"], "d1")
	t.check(bool(a["ok"]) and int(a["dep"]) == 1 and bool(a["saved"]) and String(a["back"]) == "", "drop: one in")
	t.eq(f.meta.warehouse.item_count(), n0 - 1, "no second take from the warehouse")
	t.check(f.meta.warehouse.has_item(r2.uid), "the other rope stays")
	t.eq(f.meta.tech_levels, lv0, "levels unchanged")
	t.check(g.holding() == -1 and g.given.has(str(r1.uid)), "hand empty, uid booked as given")
	var again := g.drop(q["ticket"], "d1")
	t.check(bool(again["replay"]) and _dep(f, &"rope_coil") == 1, "same req: replay, no second deposit")
	var other: Dictionary = (q["ticket"] as Dictionary).duplicate()
	other["dep"] = 5
	t.eq(String(g.drop(other, "d1")["why"]), Q.X_REQ, "same req, other ticket: refused")
	t.eq(_dep(f, &"rope_coil"), 1, "still one")


static func run_switch_swap_cancel(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "swap")
	var r1 := _add(f, &"rope_coil")
	var r2 := _add(f, &"rope_coil")
	var g := _g(f)
	var home1 := _spot(f, r1.uid)
	var home2 := _spot(f, r2.uid)
	g.lift(r1.uid)
	var q1 := g.quote(TECH)
	t.eq(String(g.quote(&"no_such_tech")["why"]), Q.X_TECH, "switch to a missing tech: refused")
	t.eq(g.holding(), r1.uid, "switching tech keeps the item in hand")
	t.eq(g.quote(TECH)["ticket"], q1["ticket"], "back to the chosen tech: same ticket")
	var u := g.cancel()
	t.check(bool(u["ok"]) and String(u["back"]) == Q.BACK_HOME, "undo: back home")
	t.eq(_spot(f, r1.uid), home1, "same page, origin, rotation")
	t.eq(String(g.cancel()["why"]), Q.X_EMPTY, "undo with empty hand: refused")
	g.lift(r2.uid)
	var s := g.drop(q1["ticket"], "sw")
	t.check(String(s["why"]) == Q.X_OTHER and String(s["back"]) == Q.BACK_HOME, "same name, other uid: refused, returned")
	t.eq(_spot(f, r2.uid), home2, "rope 2 back home")
	t.check(_dep(f, &"rope_coil") == 0 and g.given.is_empty(), "nothing booked")
	t.eq(String(g.drop(q1["ticket"], "sw2")["why"]), Q.X_EMPTY, "drop with empty hand")


static func run_full_and_stale(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "full")
	var r1 := _add(f, &"rope_coil")
	var r2 := _add(f, &"rope_coil")
	var r3 := _add(f, &"rope_coil")
	var g := _g(f)
	g.lift(r2.uid)
	var old := g.quote(TECH)
	g.cancel()
	g.lift(r1.uid)
	g.drop(g.quote(TECH)["ticket"], "f1")
	g.lift(r2.uid)
	var st := g.drop(old["ticket"], "f2")
	t.check(String(st["why"]) == Q.X_STALE and String(st["back"]) == Q.BACK_HOME, "progress moved: stale, returned")
	g.lift(r2.uid)
	t.check(bool(g.drop(g.quote(TECH)["ticket"], "f3")["ok"]), "second rope in")
	g.lift(r3.uid)
	var fq := g.quote(TECH)
	t.check(String(fq["why"]) == Q.X_NEED and int(fq["ticket"]["need"]) == 0, "rope full: no quote")
	var fd := g.drop(fq["ticket"], "f4")
	t.check(String(fd["why"]) == Q.X_NEED and f.meta.warehouse.has_item(r3.uid), "drop when full: refused, returned")
	t.eq(_dep(f, &"rope_coil"), 2, "exactly two booked")


static func run_research_off_and_level(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "off")
	var r1 := _add(f, &"rope_coil")
	var off := _g(f, {K.TECH_RESEARCH: false})
	t.check(bool(off.lift(r1.uid)["ok"]), "lift works while research is off")
	var q := off.quote(TECH)
	var d := off.drop(q["ticket"], "o1")
	t.check(String(d["why"]).begins_with(H.PREFIX) and String(d["back"]) == Q.BACK_HOME, "research off: refused, returned")
	t.check(_dep(f, &"rope_coil") == 0 and f.meta.warehouse.has_item(r1.uid), "nothing booked, rope home")
	var g := _g(f)
	g.lift(r1.uid)
	var q2 := g.quote(TECH)
	f.meta.tech_levels[String(TECH)] = 2
	var lv := g.drop(q2["ticket"], "o2")
	t.check(String(lv["why"]) == Q.X_LEVEL and f.meta.warehouse.has_item(r1.uid), "level moved: refused, returned")
	var none := Q.new(H.new(null, K.snapshot({})))
	t.eq(String(none.lift(r1.uid)["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: refused")


static func run_moved_and_stranded(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "back")
	var r1 := _add(f, &"rope_coil")
	var g := _g(f)
	var home := _spot(f, r1.uid)
	g.lift(r1.uid)
	var block := ItemInstance.create(f.items.get_def(&"rope_coil"), int(home[2]))
	block.uid = f.meta.allocate_uid()
	t.check(f.meta.warehouse.place(block, home[1], int(home[2]), int(home[0])), "another item takes the spot")
	var m := g.cancel()
	t.check(String(m["back"]) == Q.BACK_MOVED and f.meta.warehouse.has_item(r1.uid), "spot taken: placed elsewhere")
	g.lift(r1.uid)
	var guard := 0
	while guard < 4000:
		var fill := ItemInstance.create(f.items.get_def(&"rope_coil"), 0)
		fill.uid = f.meta.allocate_uid()
		if not f.meta.warehouse.try_add(fill, true):
			break
		guard += 1
	var pages := f.meta.warehouse.page_count()
	var s := g.cancel()
	t.check(String(s["back"]) == Q.BACK_STRANDED and g.holding() == -1, "warehouse full: stranded")
	t.check(g.stranded.size() == 1 and int(g.stranded[0]["uid"]) == r1.uid, "stranded record keeps the uid")
	t.eq(String(g.stranded[0]["item"]["def"]), "rope_coil", "stranded record keeps the item")
	t.eq(f.meta.warehouse.page_count(), pages, "no page added behind the player's back")
	t.check(not f.meta.warehouse.has_item(r1.uid) and _dep(f, &"rope_coil") == 0, "not booked anywhere else")


static func run_write_fail_and_restore(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	var r1 := _add(f, &"rope_coil")
	var r2 := _add(f, &"rope_coil")
	var g := _g(f)
	g.lift(r1.uid)
	var q := g.quote(TECH)
	var g2 := _g(f)
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	t.eq(g2.holding(), r1.uid, "held item survives a round trip")
	var tk: Dictionary = JSON.parse_string(JSON.stringify(q["ticket"]))
	f.newer_slot = 1     # 写盘失败
	var a := g2.drop(tk, "w1")
	t.check(bool(a["ok"]) and not bool(a["saved"]) and _dep(f, &"rope_coil") == 1, "booked, write failed")
	f.newer_slot = 0
	var b := g2.drop(tk, "w1")
	t.check(bool(b["replay"]) and bool(b["saved"]) and _dep(f, &"rope_coil") == 1, "retry writes only")
	var g3 := _g(f)
	g3.from_dict(JSON.parse_string(JSON.stringify(g2.to_dict())))
	var c3 := g3.drop(tk, "w1")
	t.check(bool(c3["replay"]) and _dep(f, &"rope_coil") == 1, "after reload: replay, no second deposit")
	var dup := ItemInstance.create(f.items.get_def(&"rope_coil"), 0)
	dup.uid = r1.uid
	f.meta.warehouse.try_add(dup, true)
	g3.lift(r1.uid)
	var x := g3.drop(g3.quote(TECH)["ticket"], "w2")
	t.check(String(x["why"]) == Q.X_GIVEN and f.meta.warehouse.has_item(r1.uid), "given uid again: refused, returned")
	t.check(_dep(f, &"rope_coil") == 1 and f.meta.warehouse.has_item(r2.uid), "still one booked, rope 2 untouched")
