## P07-L2-14 A2 the seven normal character cards ([P07ActionLedgerCards]) on the ledger: the card's check list (1/3
## picked three times to 4/6, a rest to 5/6; the same pick again, skip then pick later, picking at 0, a map and a faith
## change, a read-back and a new run; the first upgrade before any spend shows six and no keep; 8 opening layers hide
## light step; scurry and case the mark leave after three; two momentum give 6; two see through block 8 / 24 at 0 / 4
## insight), what L2-15 and L1-16 / 18 read, old saves, and that nothing outside is touched.
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const GENERIC: Array = ["card_hp_flat", "card_stamina_flat", "card_weapon_damage"]


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _lr(s: Dictionary) -> Array:
	return [int(s["left"]), int(s["cap"])]


## Spend [param n] chances with ambushes (each its own encounter, won)
static func _spend(s0: Dictionary, n: int) -> Dictionary:
	var s := s0
	for i in n:
		s = L.enter(s, "spend%d" % int(s["enc_no"]))["state"]
		s = L.request(s, {"req": "sp%d" % int(s["enc_no"]), "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": L.A_AMBUSH})["state"]
		s = L.battle_over(s, true)["state"]
	return s


## Open upgrade [param id] and take [param card]
static func _up(s: Dictionary, id: String, card: String, ctx: Dictionary = {}) -> Dictionary:
	var o: Dictionary = C.open_up(s, id, {"generic": GENERIC})["state"]
	return C.pick(o, id, card, "req:" + id, ctx)["state"]


static func run_keep(t: TestCase) -> void:
	var s := L.fresh("R1")
	var first := C.open_up(s, "R1:lv2:1", {"generic": GENERIC})
	t.eq([first["res"]["offer"], first["res"]["generic"]], [[C.C_LIGHT, C.C_SCURRY, C.C_MOMENTUM, C.C_SEE, C.C_SEIZE, C.C_CASE], GENERIC], "the first upgrade before any spend: the six and the normal cards, no keep")
	s = C.skip(first["state"], "R1:lv2:1")["state"]
	s = _spend(s, 2)
	t.eq(_lr(s), [1, 3], "two spent: 1/3")
	for i in 3:
		var id := "R1:lv%d:1" % (i + 3)
		var o := C.open_up(s, id, {"generic": GENERIC})
		t.eq((o["res"]["offer"] as Array).has(C.C_KEEP), true, "upgrade %d after the first spend: keep is offered" % (i + 2))
		t.eq(C.preview_text(o["state"], C.C_KEEP), "随机应变 %d/%d → %d/%d" % [1 + i, 3 + i, 2 + i, 4 + i], "the preview shows now and then")
		s = C.pick(o["state"], id, C.C_KEEP, "k%d" % i)["state"]
	t.eq([_lr(s), C.copies(s, C.C_KEEP)], [[4, 6], 3], "1/3 → 2/4 → 3/5 → 4/6")
	s = L.rest(s, "rest:R1:m1:n9")["state"]
	t.eq(_lr(s), [5, 6], "a rest: 5/6")
	t.eq(L.rest(s, "rest:R1:m1:n9")["why"], L.X_REST_SEEN, "the same rest gives no second one")


static func run_upgrade_once(t: TestCase) -> void:
	var s := _spend(L.fresh("R1"), 1)
	var o: Dictionary = C.open_up(s, "u1", {"generic": GENERIC})["state"]
	var p := C.pick(o, "u1", C.C_KEEP, "r1")
	var after: Dictionary = p["state"]
	var again := C.pick(after, "u1", C.C_KEEP, "r1")
	t.eq([again["res"]["replay"], again["state"] == after, _lr(after)], [true, true, [3, 4]], "the same pick request again: the first answer, nothing added")
	var twice := C.pick(after, "u1", C.C_LIGHT, "r2")
	t.eq([twice["why"], twice["state"] == after], [C.X_PICKED, true], "a second pick on the same upgrade: refused")
	var reopen := C.open_up(after, "u1", {"generic": GENERIC})
	t.eq([reopen["res"]["replay"], reopen["state"] == after, String(reopen["res"]["state"])], [true, true, C.UP_PICKED], "reopening the same upgrade gives back the same record")
	var bad := C.pick(o, "u1", C.C_KEEP + "x", "r3")
	t.eq([bad["why"], C.pick(o, "nope", C.C_KEEP, "r4")["why"]], [C.X_NOT_OFFERED, C.X_NO_UP], "a card not offered, an upgrade not opened")
	var gen := C.pick(o, "u1", "card_hp_flat", "r5")
	t.eq([gen["ok"], _lr(gen["state"]), String(gen["res"]["pick"])], [true, [2, 3], "card_hp_flat"], "a normal card instead: the ledger does not move, the upgrade is used")


static func run_skip_zero(t: TestCase) -> void:
	var s := _spend(L.fresh("R1"), 3)
	t.eq(_lr(s), [0, 3], "all spent: 0/3")
	s = C.open_up(s, "u1", {"generic": GENERIC})["state"]
	s = C.skip(s, "u1")["state"]
	t.eq([C.skip(s, "u1")["why"], C.pick(s, "u1", C.C_KEEP, "x")["why"]], [C.X_SKIPPED, C.X_SKIPPED], "a skipped upgrade stays skipped")
	s = _up(s, "u2", C.C_KEEP)
	t.eq(_lr(s), [1, 4], "skipped, then the next upgrade at 0: keep gives 1/4")


static func run_switch_load(t: TestCase) -> void:
	var s := _spend(L.fresh("R1"), 1)
	s = _up(s, "u1", C.C_KEEP)
	s = _up(s, "u2", C.C_CASE)
	var before := C.snapshot(s)
	s = C.switch(s, "map", "m2")["state"]
	s = C.switch(s, "faith", "sun")["state"]
	t.eq([C.snapshot(s)["counts"], C.snapshot(s)["ups"]], [before["counts"], before["ups"]], "a map change and a faith change: nothing granted again, nothing lost")
	var back := L.read_back(s)
	t.eq([back, C.open_up(back, "u1", {})["state"] == back, C.pick(back, "u2", C.C_CASE, "req:u2")["state"] == back], [s, true, true], "read back: the same; reopening or resending changes nothing")
	var n: Dictionary = L.new_run(s, "R2")["state"]
	t.eq([_lr(n), C.copies(n, C.C_KEEP), C.case_count(n), n["ups"], int(n["ups_opened"])], [[3, 3], 0, 0, {}, 0], "a new run: 3/3, no card, no upgrade")
	var old := C.from_old("R0", 1)
	t.eq([_lr(old), C.copies(old, C.C_KEEP), int(old["first_spend_up"])], [[1, 3], 0, -1], "an old save with 1 left: 1/3, not topped up")
	t.eq(_lr(C.from_old("R0", 9)), [3, 3], "an old count above 3 is held to 3")


static func run_hide(t: TestCase) -> void:
	var s := L.fresh("R1")
	t.eq(C.why_hidden(s, C.C_LIGHT, 0, {"base": 8}), C.X_GONE, "already 8 opening layers: light step hidden")
	t.eq(C.why_hidden(s, C.C_LIGHT, 0, {"base": 7}), C.X_OK, "7: still offered")
	for i in 7:
		s = _up(s, "l%d" % i, C.C_LIGHT)
	t.eq([C.copies(s, C.C_LIGHT), C.opening_layers(s), C.why_hidden(s, C.C_LIGHT, 0)], [7, 8, C.X_GONE], "1 inherent and seven light steps: 8, hidden")
	var o := C.open_up(s, "l7", {"generic": GENERIC})
	t.eq((o["res"]["offer"] as Array).has(C.C_LIGHT), false, "the next offer has no light step")
	var t2 := L.fresh("R1")
	for i in 3:
		t2 = _up(t2, "s%d" % i, C.C_SCURRY)
		t2 = _up(t2, "c%d" % i, C.C_CASE)
	var offer: Array = C.open_up(t2, "z", {"generic": GENERIC})["res"]["offer"]
	t.eq([C.copies(t2, C.C_SCURRY), C.case_count(t2), offer.has(C.C_SCURRY), offer.has(C.C_CASE)], [3, 3, false, false], "scurry and case the mark leave after three")
	var t3 := L.fresh("R1")
	for i in 4:
		t3 = _up(t3, "m%d" % i, C.C_MOMENTUM)
		t3 = _up(t3, "e%d" % i, C.C_SEE)
		t3 = _up(t3, "z%d" % i, C.C_SEIZE)
	t.eq([C.copies(t3, C.C_MOMENTUM), C.copies(t3, C.C_SEE), C.copies(t3, C.C_SEIZE)], [4, 4, 4], "momentum, see through, seize repeat")
	var two := L.fresh("R1")
	var pa: Dictionary = C.open_up(two, "a", {"generic": GENERIC})["state"]
	var pb: Dictionary = C.open_up(pa, "b", {"generic": GENERIC})["state"]
	for i in 2:
		pb = _up(pb, "c%d" % i, C.C_CASE)
	pb = C.pick(pb, "a", C.C_CASE, "ra")["state"]
	var late := C.pick(pb, "b", C.C_CASE, "rb")
	t.eq([C.case_count(pb), late["why"], late["state"] == pb], [3, C.X_GONE, true], "two upgrades open at once: the one picked later cannot take a fourth copy")


static func run_preview(t: TestCase) -> void:
	var s := L.fresh("R1")
	s = _up(s, "m1", C.C_MOMENTUM)
	t.eq(C.preview(s, C.C_MOMENTUM)["then"], 6, "two momentum give 6")
	s = _up(s, "e1", C.C_SEE)
	t.eq([C.preview(s, C.C_SEE, {"insight": 0})["then"], C.preview(s, C.C_SEE, {"insight": 4})["then"]], [8, 24], "two see through block 8 at 0 insight, 24 at 4")
	t.eq(C.preview(s, C.C_SEIZE)["then"], [4, 8], "one seize: +4, +8 before the foe acts")
	t.eq([C.case_pct(3, false), C.case_pct(3, true), C.case_pct(1, false), C.case_pct(0, true)], [85, 95, 75, 70], "case the mark: 85 / 95 with three, 75 with one")
	t.eq(C.preview(s, C.C_LIGHT, {"base": 1})["then"], 2, "light step from 1 to 2")
	var lines: Array = []
	for lang in ["zh", "en"]:
		for card in C.CARDS:
			var line := C.preview_text(s, card, lang, {"insight": 4})
			if line == "" or line.contains("%d") or line.contains("%s") or line.contains("%" + "%"):
				lines.append([lang, card, line])
	t.eq(lines, [], "every preview line fills in both languages")
	t.eq(C.preview_text(s, C.C_SEE, "zh", {"insight": 4}), "敌人首次要扣你生命时抵消 12 → 24 点（洞察 4 层）", "see through zh")


static func run_handoff(t: TestCase) -> void:
	var s := _spend(L.fresh("R1"), 1)
	s = _up(s, "R1:lv2:1", C.C_KEEP)
	s = _up(s, "R1:lv3:1", C.C_CASE)
	var snap := C.snapshot(s)
	t.eq([snap["left"], snap["cap"], (snap["ups"] as Array).size(), snap["ups"][0]["id"], snap["ups"][0]["before"]["cap"], snap["ups"][0]["after"]["cap"], snap["counts"][C.C_CASE]], [3, 4, 2, "R1:lv2:1", 3, 4, 1], "L1-16 / 18: upgrade ids with before and after, the copies")
	t.eq(C.case_count(s), 1, "L2-15: copies of case the mark")
	var missing: Array = []
	for lang in ["zh", "en"]:
		for key in C.REASONS + C.CARDS:
			if not (C.TEXT[lang] as Dictionary).has(key):
				missing.append([lang, key])
	t.eq(missing, [], "every card and reason has its zh and en text")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261220)
	var r0 := randi()
	seed(20261220)
	var s := _spend(L.fresh("R1"), 1)
	var keep: Dictionary = s.duplicate(true)
	var o := C.open_up(s, "u", {"generic": GENERIC})
	C.pick(o["state"], "u", C.C_KEEP, "r")
	C.skip(o["state"], "u")
	C.switch(s, "map", "m9")
	t.eq(s, keep, "the state passed in is never changed")
	t.eq(randi(), r0, "the global random stream is not drawn")
	t.eq(ItemInstance._next_uid, uid0, "no item uid is taken")
	t.eq(_user_files(), files, "nothing under user:// changes")
