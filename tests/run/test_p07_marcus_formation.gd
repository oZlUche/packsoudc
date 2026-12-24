## P07-L2-09 A1 "what lies next to the phalera" ([P07MarcusFormation], [P07MarcusFormationEffect],
## [P07MarcusFormationPractice]): contact only straight up / down / left / right as the items really lie (rotation, a
## multi-cell item through two sides, a diagonal, no phalera), 02P2 discipline (6 a shield, two at most, block +2 for
## the first 5 s with a weapon next to it), 02P4 cross cover (each axis on its own, one item never twice, +10% of base
## damage in the same term as the phalera's own percent, under 6 s), 02S1 in step (+5 on each one's first autonomous
## hit), 02S2 hold the line (twice the base block, 16 at most, never more than the loss), real fights at fight 1
## (bronze) and fight 5 (silver), no card / held but unused / used, and the practice leaving the uid counter, the
## global random stream and user:// alone.
extends RefCounted

const F := preload("res://core/run/faith/p07_marcus_formation.gd")
const E := preload("res://core/run/faith/p07_marcus_formation_effect.gd")
const P := preload("res://core/run/faith/p07_marcus_formation_practice.gd")


static func fx(v: float) -> int:
	return StatMath.from_float(v)


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


## The keys touching the phalera: {dir: key}
static func named(built: Dictionary) -> Dictionary:
	var c := F.contacts(built["board"] as GridInventory)
	var out := {}
	for d in F.DIRS:
		out[d] = P.key_of(built, int(c["dirs"][d]))
	return out


## A board of your own: the phalera at [constant P.AT] and [param rows] {key: [def id, origin, rot]}; practice uids
static func custom(rows: Dictionary) -> Dictionary:
	var saved := ItemInstance._next_uid
	ItemInstance._next_uid = P.UID_BASE + 100
	var b := GridInventory.new(Vector2i(8, 6), 1, false)
	var built := {"board": b, "keys": {}, "placed": {}}
	var ph := ItemInstance.create(P.items().get_def(F.PHALERA))
	b.place(ph, P.AT, 0)
	built["phalera"] = ph.uid
	var keys: Array = rows.keys()
	keys.sort()
	for k in keys:
		var row: Array = rows[k]
		var def: ItemDef = row[0] if row[0] is ItemDef else P.items().get_def(StringName(String(row[0])))
		var inst := ItemInstance.create(def, int(row[2]))
		var ok := b.place(inst, row[1] as Vector2i, int(row[2]))
		built["placed"][k] = ok
		if ok:
			built["keys"][k] = inst.uid
	ItemInstance._next_uid = saved
	return built


static func uid(built: Dictionary, key: String) -> int:
	return int((built["keys"] as Dictionary).get(key, 0))


static func run_contact(t: TestCase) -> void:
	for layout in P.LAYOUT_ORDER:
		var built := P.board_of(layout)
		for k in built["placed"]:
			t.check(bool(built["placed"][k]), "%s: %s placed" % [layout, k])
	t.eq(named(P.board_of("line")), {"up": "buckler", "down": "kite", "left": "sword", "right": "axe"}, "line: two shields up / down, two weapons left / right")
	t.eq(named(P.board_of("corner")), {"up": "axe", "down": "kite", "left": "sword", "right": "buckler"}, "corner: the axe up, the buckler right")
	var off := P.board_of("off")
	t.eq(named(off), {"up": "buckler", "down": "kite", "left": "", "right": ""}, "off: left / right empty")
	var diag: Array = []
	for u in F.contacts(off["board"] as GridInventory)["diag"]:
		diag.append(P.key_of(off, int(u)))
	diag.sort()
	t.eq(diag, ["axe", "sword"], "off: the two weapons only touch corners (diagonal, not counted)")
	var hook := P.board_of("hook")
	var hc := F.contacts(hook["board"] as GridInventory)
	t.eq(named(hook), {"up": "cleaver", "down": "kite", "left": "cleaver", "right": "axe"}, "hook: the L-shaped cleaver touches up and left")
	t.eq(hc["items"][uid(hook, "cleaver")], ["up", "left"], "hook: the cleaver is one item with two sides")
	t.eq((hc["items"] as Dictionary).size(), 3, "hook: three items touch (the cleaver once)")
	var bare := P.board_of("bare")
	var bc := F.contacts(bare["board"] as GridInventory)
	t.eq([int(bc["phalera"]), named(bare)], [0, {"up": "", "down": "", "left": "", "right": ""}], "bare: no phalera, nothing counts")
	# rotation: the same axe turned
	var lying := P.board_of("line", 1, {"axe": [Vector2i(4, 1), 1]})
	t.eq([bool(lying["placed"]["axe"]), named(lying)["right"]], [true, ""], "axe turned flat one row up: only a corner, not counted")
	var standing := P.board_of("line", 1, {"axe": [Vector2i(4, 0), 0]})
	t.eq([bool(standing["placed"]["axe"]), named(standing)["right"]], [true, "axe"], "axe standing upright at (4,0): its bottom cell still touches right")
	# a C-shaped bow around the phalera: up, left, down are one item
	var bent := P.items().get_def(&"crude_bow").duplicate() as ItemDef     # 上下都绕过来的弯形：现在没有这种武器，借弓改一把
	bent.shape = ItemShape.from_ascii(["11", "10", "11"])
	var bow := custom({"bow": [bent, Vector2i(2, 1), 0], "axe": ["hand_axe", Vector2i(4, 2), 1]})
	var wc := F.contacts(bow["board"] as GridInventory)
	t.eq(wc["items"][uid(bow, "bow")], ["up", "down", "left"], "a C-shaped bow touches up, down and left as one item")


static func run_discipline(t: TestCase) -> void:
	var line := P.board_of("line")
	var d := F.discipline(line["board"] as GridInventory, F.contacts(line["board"] as GridInventory))
	t.eq([String(d["why"]), (d["shields"] as Array).size(), int(d["shield"]), bool(d["weapon_next"]), int(d["block"])],
		["", 2, 12, true, 2], "line: two shields 12, a weapon next to it -> block +2")
	t.eq(d["shields"], [uid(line, "buckler"), uid(line, "kite")], "the counted shields in up / down / left / right order")
	var hook := P.board_of("hook")
	var dh := F.discipline(hook["board"] as GridInventory, F.contacts(hook["board"] as GridInventory))
	t.eq([(dh["shields"] as Array).size(), int(dh["shield"]), int(dh["block"])], [1, 6, 2], "hook: one shield 6")
	var off := P.board_of("off")
	var doff := F.discipline(off["board"] as GridInventory, F.contacts(off["board"] as GridInventory))
	t.eq([int(doff["shield"]), bool(doff["weapon_next"]), int(doff["block"])], [12, false, 0], "off: weapons only on corners -> no block bonus")
	var apart := P.board_of("apart")
	var da := F.discipline(apart["board"] as GridInventory, F.contacts(apart["board"] as GridInventory))
	t.eq([String(da["why"]), int(da["shield"]), int(da["block"])], ["no_shield", 0, 0], "apart: no shield touching -> nothing")
	var bare := P.board_of("bare")
	t.eq(String(F.discipline(bare["board"] as GridInventory, F.contacts(bare["board"] as GridInventory))["why"]), "no_phalera", "bare: no phalera")
	var trio := custom({"buckler": ["riposte_buckler", Vector2i(3, 0), 0], "kite": ["kite_shield", Vector2i(3, 3), 0],
		"round": ["steel_round_shield", Vector2i(4, 1), 0], "sword": ["shortsword", Vector2i(0, 2), 1]})
	var d3 := F.discipline(trio["board"] as GridInventory, F.contacts(trio["board"] as GridInventory))
	t.eq([d3["shields"], d3["extra"], int(d3["shield"])], [[uid(trio, "buckler"), uid(trio, "kite")], [uid(trio, "round")], 12],
		"three shields touching: two count (12), the third is past the cap")


static func run_cover(t: TestCase) -> void:
	var line := P.board_of("line")
	var c := F.cover(line["board"] as GridInventory, F.contacts(line["board"] as GridInventory))
	t.eq([String(c["h"]["why"]), c["h"]["uids"], String(c["v"]["why"])], ["", [uid(line, "sword"), uid(line, "axe")], "half"],
		"line: left / right two different weapons; up / down are shields")
	t.eq(c["uids"], [uid(line, "sword"), uid(line, "axe")], "line: the two boosted weapons")
	var corner := P.board_of("corner")
	var cc := F.cover(corner["board"] as GridInventory, F.contacts(corner["board"] as GridInventory))
	t.eq([String(cc["h"]["why"]), String(cc["v"]["why"]), (cc["uids"] as Array).size()], ["half", "half", 0], "corner: no axis has two weapons")
	var hook := P.board_of("hook")
	var hc := F.cover(hook["board"] as GridInventory, F.contacts(hook["board"] as GridInventory))
	t.eq([hc["uids"], String(hc["v"]["why"])], [[uid(hook, "cleaver"), uid(hook, "axe")], "half"], "hook: the cleaver (left) and the axe (right)")
	var bent := P.items().get_def(&"crude_bow").duplicate() as ItemDef     # 上下都绕过来的弯形：现在没有这种武器，借弓改一把
	bent.shape = ItemShape.from_ascii(["11", "10", "11"])
	var bow := custom({"bow": [bent, Vector2i(2, 1), 0], "axe": ["hand_axe", Vector2i(4, 2), 1]})
	var bc := F.cover(bow["board"] as GridInventory, F.contacts(bow["board"] as GridInventory))
	t.eq([String(bc["v"]["why"]), String(bc["h"]["why"]), bc["uids"]], ["one_item", "", [uid(bow, "bow"), uid(bow, "axe")]],
		"the bow up and down is one item (no pair); left bow / right axe is a pair; the bow counted once")
	var four := custom({"bow": ["cleaver", Vector2i(2, 1), 0], "axe": ["hand_axe", Vector2i(4, 2), 1],
		"spear": ["short_spear", Vector2i(3, 3), 1]})
	var fc := F.cover(four["board"] as GridInventory, F.contacts(four["board"] as GridInventory))
	t.eq([fc["h"]["uids"], fc["v"]["uids"], fc["uids"]], [[uid(four, "bow"), uid(four, "axe")], [uid(four, "bow"), uid(four, "spear")],
		[uid(four, "bow"), uid(four, "axe"), uid(four, "spear")]], "both axes hold: the cleaver is on both, still boosted once")


static func run_picks(t: TestCase) -> void:
	var line := P.board_of("line")
	var b := line["board"] as GridInventory
	var c := F.contacts(b)
	t.eq(String(F.step_why(b, c, uid(line, "sword"), uid(line, "axe"))), "", "02S1: sword + axe")
	t.eq(String(F.step_why(b, c, uid(line, "sword"), uid(line, "sword"))), "same", "02S1: one weapon twice")
	t.eq(String(F.step_why(b, c, uid(line, "sword"), uid(line, "kite"))), "not_weapon", "02S1: a shield")
	t.eq(String(F.step_why(b, c, uid(line, "sword"), 0)), "none", "02S1: nothing picked")
	var off := P.board_of("off")
	t.eq(String(F.step_why(off["board"] as GridInventory, F.contacts(off["board"] as GridInventory), uid(off, "sword"), uid(off, "axe"))),
		"not_next", "02S1: weapons on corners")
	var bare := P.board_of("bare")
	t.eq(String(F.step_why(bare["board"] as GridInventory, F.contacts(bare["board"] as GridInventory), uid(bare, "sword"), uid(bare, "axe"))),
		"no_phalera", "02S1: no phalera")
	t.eq([String(F.hold_why(b, c, uid(line, "kite"))), F.hold_cut(F.def_of(b, uid(line, "kite")))], ["", 16], "02S2: kite block 9 -> 18 capped 16")
	t.eq([String(F.hold_why(b, c, uid(line, "buckler"))), F.hold_cut(F.def_of(b, uid(line, "buckler")))], ["", 8], "02S2: buckler block 4 -> 8")
	t.eq(String(F.hold_why(b, c, uid(line, "sword"))), "not_shield", "02S2: a weapon")
	var apart := P.board_of("apart")
	t.eq(String(F.hold_why(apart["board"] as GridInventory, F.contacts(apart["board"] as GridInventory), uid(apart, "kite"))), "not_next", "02S2: a shield away from it")
	t.eq([F.hold_cut(P.items().get_def(&"steel_round_shield")), F.hold_cut(P.items().get_def(&"round_shield")),
		F.hold_cut(P.items().get_def(&"legion_tower_shield"))], [14, 10, 16], "02S2 cut: 7 -> 14, 5 -> 10, 12 -> 24 capped 16")


static func _hit_at(out: Dictionary, key: String, at: float) -> Dictionary:
	for h in P.hits_of(out, key):
		if int(h["t"]) == fx(at):
			return h
	return {}


static func run_fight_line(t: TestCase) -> void:
	var out := P.play("a1_line", 1)
	var taken: Array = out["taken"]
	t.eq([int(taken[0]["t"]), int(taken[0]["block"]), int(taken[0]["shield"]), int(taken[0]["amount"])], [fx(2.5), fx(11.0), fx(12.0), fx(5.0)],
		"fight 1, 2.5 s: 28 - block 9+2 = 17, the opening shield takes 12, 5 to Health")
	t.eq([int(taken[1]["t"]), int(taken[1]["block"]), int(taken[1]["shield"]), int(taken[1]["amount"])], [fx(5.0), fx(9.0), 0, fx(19.0)],
		"5.0 s exactly: the block bonus is over (plain 9), the shield is used up: 19")
	t.eq([String(P.line(out, E.A_GUARD_OFF).get("act", "")), int(P.line(out, E.A_GUARD_OFF).get("at", -1))], [E.A_GUARD_OFF, fx(5.0)], "the bonus is taken off at 5.0 s")
	t.eq(int(P.line(out, E.A_SHIELD_UP).get("pool", 0)), fx(12.0), "opening shield 12")
	var at6 := _hit_at(out, "sword", 6.0)
	t.eq([at6.is_empty(), int(at6.get("cover", -1))], [false, 0], "the sword hit at 6.0 s exactly: no cross cover")
	var bad: Array = []
	var crits := 0
	for h in out["hits"]:
		var want := StatMath.mul(int(h["base"]), StatMath.from_percent(10)) if int(h["t"]) < fx(6.0) else 0
		if bool(h["crit"]):
			want = StatMath.mul(want, fx(1.5))
			crits += 1
		if int(h["cover"]) != want:
			bad.append([h["t"], h["key"]])
	t.eq(bad, [], "every hit under 6 s carries base x 10% (x 1.5 on a crit), none from 6 s on")
	t.check(crits > 0, "the fight has a crit to check (%d)" % crits)
	var axe1 := _hit_at(out, "axe", 0.9)
	t.eq([int(axe1["base"]), int(axe1["cover"]), int(axe1["raw"])], [fx(6.0), fx(0.6), fx(6.6)], "fight 1: axe 6 + 0.6")
	var five := P.play("a1_line", 5)
	var axe5: Dictionary = P.hits_of(five, "axe")[0]
	t.eq([int(axe5["pct"]), int(axe5["cover"]), int(axe5["raw"])], [fx(0.05), fx(0.6), fx(6.9)],
		"fight 5 (silver): axe 6 x (1 + 5% + 10%) = 6.9, the two percents in one term")
	t.check(int(axe5["t"]) < fx(0.9), "fight 5: the silver phalera's +5%% speed moves the axe's first hit before 0.9 s (%d)" % int(axe5["t"]))
	var fire5: Array = five["fires"][0]
	t.eq([String(fire5[1]), int(fire5[3])], ["axe", fx(3.0)], "fight 5: the axe pays 4 x (1 - 20% drill - 5% silver) = 3")


static func run_fight_layouts(t: TestCase) -> void:
	var corner := P.play("a1_corner", 1)
	t.eq([P.lines(corner, E.A_COVER).size(), int(P.line(corner, E.A_SHIELD_UP).get("pool", 0)), P.line(corner, E.A_GUARD_ON).is_empty()],
		[0, fx(12.0), false], "corner: no cross cover; the shields and the block bonus as in line")
	var corner5 := P.play("a1_corner", 5)
	t.eq([int(P.hits_of(corner5, "axe")[0]["pct"]), int(P.hits_of(corner5, "sword")[0]["pct"])], [fx(0.05), fx(0.05)],
		"corner fight 5: both weapons still next to the silver phalera (+5%)")
	var off := P.play("a1_off", 5)
	t.eq([P.line(off, E.A_GUARD_ON).is_empty(), P.lines(off, E.A_STEP).size(), String(off["plan"]["s1_why"]), int(P.hits_of(off, "axe")[0]["pct"])],
		[true, 0, "not_next", 0], "off fight 5: no block bonus, 02S1 refused (corners), no silver percent")
	t.eq([int(off["taken"][0]["block"]), int(off["taken"][0]["shield"]), int(off["taken"][0]["amount"])], [fx(9.0), fx(12.0), fx(7.0)], "off: 28 - 9 - 12 = 7")
	var hook := P.play("a1_hook", 1)
	var cleaver := 0
	var wrong := 0
	for h in P.hits_of(hook, "cleaver"):
		if int(h["t"]) < fx(6.0):
			cleaver += 1
			if int(h["cover"]) != fx(1.0) and not (int(h["cover"]) == fx(1.5)):
				wrong += 1
	t.eq([cleaver > 0, wrong, P.lines(hook, E.A_COVER).size() >= cleaver], [true, 0, true], "hook: the cleaver (two sides) gets +10% once per hit (1.0, or 1.5 on a crit)")
	t.eq(int(P.line(hook, E.A_SHIELD_UP).get("pool", 0)), fx(6.0), "hook: one shield 6")
	var step := P.play("a1_step", 1)
	var steps := P.lines(step, E.A_STEP)
	t.eq(steps.size(), 2, "02S1: two steps")
	t.eq([int(P.hits_of(step, "axe")[0]["step"]), int(P.hits_of(step, "sword")[0]["step"]), int(P.hits_of(step, "axe")[1]["step"]),
		int(P.hits_of(step, "sword")[1]["step"])], [fx(5.0), fx(5.0), 0, 0], "02S1: +5 on each one's first hit only")
	var hold := P.play("a1_hold", 1)
	t.eq([int(hold["taken"][0]["hold"]), int(hold["taken"][0]["amount"]), int(hold["taken"][1]["hold"])], [fx(16.0), fx(3.0), 0],
		"02S2: 28 - block 9 = 19 would take Health; 16 off, 3 left; only the first hit")
	var all := P.play("a1_all", 1)
	t.eq([int(all["taken"][0]["block"]), int(all["taken"][0]["shield"]), int(all["taken"][0]["hold"]), int(all["taken"][0]["amount"])],
		[fx(11.0), fx(12.0), fx(5.0), 0], "all four: block 11, shield 12, then 02S2 takes the 5 left (it is used up)")
	var bare := P.play("a1_bare", 1)
	var none := P.play("a1_bare", 1, {"held": []})
	t.eq(bare["sig"], none["sig"], "bare: with the four cards held the fight is the same as without")
	t.eq(String(P.line(bare, E.A_CLOSED).get("card", "")), F.P2, "bare: 02P2 is closed (no shield next to a phalera)")


## Card [param card]: {none, held (held, not used), used} fights; the first two must be the same fight
static func three(card: String) -> Dictionary:
	var used_row := {}
	var unused_row := {}
	match card:
		F.P2:
			used_row = {"layout": "line", "held": [F.P2]}
			unused_row = {"layout": "apart", "held": [F.P2]}
		F.P4:
			used_row = {"layout": "line", "held": [F.P4]}
			unused_row = {"layout": "corner", "held": [F.P4]}
		F.S1:
			used_row = {"layout": "line", "held": [F.S1], "s1": ["sword", "axe"]}
			unused_row = {"layout": "line", "held": [F.S1]}
		F.S2:
			used_row = {"layout": "line", "held": [F.S2], "s2": "kite"}
			unused_row = {"layout": "line", "held": [F.S2]}
	var out := {}
	out["used"] = P.play("a1_line", 1, used_row)["sig"]
	out["used_none"] = P.play("a1_line", 1, {"layout": used_row["layout"], "held": []})["sig"]
	out["held"] = P.play("a1_line", 1, unused_row)["sig"]
	out["held_none"] = P.play("a1_line", 1, {"layout": unused_row["layout"], "held": []})["sig"]
	return out


static func run_three(t: TestCase) -> void:
	var same: Array = []
	var differ: Array = []
	for card in F.LAYOUT_CARDS:
		var r := three(card)
		if r["held"] == r["held_none"]:
			same.append(card)
		if r["used"] != r["used_none"]:
			differ.append(card)
	t.eq(same, F.LAYOUT_CARDS, "held but not used: the fight is the same as with no card (02P2, 02P4, 02S1, 02S2)")
	t.eq(differ, F.LAYOUT_CARDS, "used: the fight changes (02P2, 02P4, 02S1, 02S2)")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261216)
	var want := randi()
	seed(20261216)
	P.play("a1_all", 1)
	P.play("a1_all", 5)
	P.board_of("hook")
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "the uid counter is put back")
	t.eq(_user_files(), files, "user:// is untouched")
	t.eq(P.play("a1_all", 5)["sig"], P.play("a1_all", 5)["sig"], "the same fight twice is the same fight")
