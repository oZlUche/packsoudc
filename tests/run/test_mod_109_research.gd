## MOD-109：科技研究投料与升级凭据（真 GameFlow、真科技表、真 TechService）。
## 用「搬运」hauling：1 级 → 2 级要兽皮 ×1、绳卷 ×2、700 币（前置 endurance 先记 1 级）。
extends RefCounted

const K := preload("res://core/meta/mod_05/mod05_camp_keys.gd")
const H := preload("res://core/meta/mod_05/mod05_camp_host.gd")
const Q := preload("res://core/run/mod_109/mod109_research.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "mod109_"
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


static func _g(f: GameFlow, cfg: Dictionary = {}) -> Mod109Research:
	return Q.new(H.new(f, K.snapshot(cfg)))


static func _put(g: Mod109Research, inst: ItemInstance, req: String) -> Dictionary:
	return g.confirm_submit(g.quote_submit(TECH, inst.uid)["ticket"], req)


static func run_look_and_submit(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "sub")
	var hide := _add(f, &"beast_hide")
	var r1 := _add(f, &"rope_coil")
	var r2 := _add(f, &"rope_coil")
	var r3 := _add(f, &"rope_coil")
	var ore := _add(f, &"iron_ore")
	var g := _g(f)
	var before: Dictionary = f.meta.to_dict()
	var l := g.look(TECH)
	t.eq(f.meta.to_dict(), before, "look is read-only")
	t.eq(l["needed"], TechService.needed(f.meta, f.tech_of(TECH)), "needed = TechService.needed")
	t.eq(l["can_use"], {"beast_hide": [hide.uid], "rope_coil": [r1.uid, r2.uid, r3.uid]}, "usable instances listed")
	t.check(int(l["level"]) == 1 and int(l["funds"]) == 700 and not bool(l["ready"]), "level 1, fee 700, not ready")
	t.eq(String(g.quote_submit(TECH, ore.uid)["why"]), Q.X_NEED, "ore not needed")
	var q := g.quote_submit(TECH, r1.uid)
	var a := g.confirm_submit(q["ticket"], "s1")
	t.check(bool(a["ok"]) and int(a["dep"]) == 1 and bool(a["saved"]), "rope 1 in")
	t.check(f.meta.warehouse.get_item(r1.uid) == null, "rope 1 left warehouse")
	var again := g.confirm_submit(q["ticket"], "s1")
	t.check(bool(again["replay"]) and TechService.deposited(f.meta, TECH, &"rope_coil") == 1, "same req: replay, no second deposit")
	t.eq(String(g.confirm_submit(q["ticket"], "s2")["why"]), Q.X_GONE, "same piece, new req: gone")
	# 同名替换：报 r2，换成新的一卷
	var q2 := g.quote_submit(TECH, r2.uid)
	f.meta.warehouse.remove(r2.uid)
	var r4 := _add(f, &"rope_coil")
	before = f.meta.to_dict()
	t.eq(String(g.confirm_submit(q2["ticket"], "s3")["why"]), Q.X_GONE, "same-name replacement refused")
	t.eq(f.meta.to_dict(), before, "refused: untouched")
	# 进度变了：报 r3，先交了 r4
	var q3 := g.quote_submit(TECH, r3.uid)
	t.check(bool(_put(g, r4, "s4")["ok"]), "rope 2 in")
	t.eq(String(g.confirm_submit(q3["ticket"], "s5")["why"]), Q.X_STALE, "progress moved since quote: stale")
	t.eq(String(g.quote_submit(TECH, r3.uid)["why"]), Q.X_NEED, "rope line now complete")
	t.eq(TechService.deposited(f.meta, TECH, &"rope_coil"), 2, "exactly two ropes counted")
	t.check(f.meta.warehouse.get_item(r3.uid) != null, "extra rope kept")
	Support.cleanup(PREFIX + "sub")


static func run_upgrade_and_research_off(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "up")
	var hide := _add(f, &"beast_hide")
	var ropes := [_add(f, &"rope_coil"), _add(f, &"rope_coil")]
	var g := _g(f)
	var early := g.quote_upgrade(TECH)
	t.check(bool(early["ok"]) and not bool(early["ready"]), "quote shows not ready")
	t.eq(String(g.confirm_upgrade(early["ticket"], "u0")["why"]), Q.X_READY, "missing items: refused")
	t.check(bool(_put(g, hide, "h")["ok"]) and bool(_put(g, ropes[0], "a")["ok"]) and bool(_put(g, ropes[1], "b")["ok"]), "all in")
	var q := g.quote_upgrade(TECH)
	t.check(bool(q["ready"]), "ready")
	var off := _g(f, {K.TECH_RESEARCH: false})
	var spare := _add(f, &"rope_coil")
	var before: Dictionary = f.meta.to_dict()
	t.eq(String(off.confirm_upgrade(q["ticket"], "u1")["why"]), H.PREFIX + K.WHY_OFF, "research off: upgrade refused")
	t.eq(String(off.confirm_submit({"kind": "submit", "tech": "hauling", "uid": spare.uid}, "u1")["why"]), H.PREFIX + K.WHY_OFF,
		"research off: submit refused")
	t.eq(f.meta.to_dict(), before, "research off: deposits and level kept")
	t.check(bool(off.look(TECH)["ok"]) and not bool(off.look(TECH)["research"]), "research off: look still works")
	f.meta.funds = 699
	t.eq(String(g.confirm_upgrade(q["ticket"], "u1")["why"]), Q.X_READY, "699 funds: not ready")
	f.meta.funds = 1000
	var r := g.confirm_upgrade(q["ticket"], "u1")
	t.check(bool(r["ok"]) and int(r["level"]) == 2 and int(r["spent"]) == 700, "reopened: one level, fee 700")
	t.check(not f.meta.tech_deposits.has(String(TECH)), "deposits cleared by original upgrade")
	var again := g.confirm_upgrade(q["ticket"], "u1")
	t.check(bool(again["replay"]) and TechService.level(f.meta, TECH) == 2 and f.meta.funds == 300, "same req: replay, no skip")
	t.eq(String(g.confirm_upgrade(q["ticket"], "u2")["why"]), Q.X_LEVEL, "old level ticket, new req: refused")
	t.eq(TechService.level(f.meta, TECH), 2, "no level skip")
	Support.cleanup(PREFIX + "up")


static func run_save_and_write_fail(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "save")
	var hide := _add(f, &"beast_hide")
	var ropes := [_add(f, &"rope_coil"), _add(f, &"rope_coil")]
	var g := _g(f)
	t.check(bool(_put(g, hide, "h")["ok"]) and bool(_put(g, ropes[0], "a")["ok"]), "two in")
	var q := g.quote_submit(TECH, ropes[1].uid)
	var tick: Dictionary = JSON.parse_string(JSON.stringify(q["ticket"]))
	t.check(f.save_meta(), "saved")
	f.meta = MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.eq(TechService.deposited(f.meta, TECH, &"rope_coil"), 1, "round 1: progress read back")
	t.check(bool(g.confirm_submit(tick, "b")["ok"]), "round 1: JSON ticket on reloaded save")
	var qu := g.quote_upgrade(TECH)
	var tu: Dictionary = JSON.parse_string(JSON.stringify(qu["ticket"]))
	f.newer_slot = 1     # 写盘失败
	var r := g.confirm_upgrade(tu, "u")
	t.check(bool(r["ok"]) and not bool(r["saved"]), "upgraded in memory, save failed reported")
	f.newer_slot = 0
	var g2 := _g(f)
	g2.from_dict(JSON.parse_string(JSON.stringify(g.to_dict())))
	var again := g2.confirm_upgrade(tu, "u")
	t.check(bool(again["replay"]) and bool(again["saved"]), "round 2: receipt replays, retry saves only")
	t.eq(TechService.level(f.meta, TECH), 2, "one level only")
	var back := MetaSave.read(c.items, f.meta_path, f.meta_rules)
	t.check(back != null and TechService.level(back, TECH) == 2 and back.funds == 300, "saved file: level 2, fee once")
	t.eq(String(g2.confirm_upgrade({"kind": "upgrade"}, "u")["why"]), Q.X_REQ, "same req, other ticket: refused")
	Support.cleanup(PREFIX + "save")


static func run_edges(t: TestCase) -> void:
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, "edge")
	var g := _g(f)
	t.eq(String(g.look(&"nope")["why"]), Q.X_TECH, "unknown tech")
	f.meta.tech_levels[String(TECH)] = f.tech_of(TECH).tiers.size()
	t.check(bool(g.look(TECH)["max"]), "max level listed")
	t.eq(String(g.quote_upgrade(TECH)["why"]), Q.X_MAX, "max: no upgrade quote")
	var none := Q.new(H.new(null, K.snapshot()))
	t.eq(String(none.look(TECH)["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: look")
	t.eq(String(none.confirm_upgrade({"kind": "upgrade"}, "n")["why"]), H.PREFIX + H.WHY_NO_SERVICE, "no service: upgrade")
	Support.cleanup(PREFIX + "edge")
