## P07-L2-11 A1 "eat the last one" ([P07GardenerSeed], [P07GardenerSeedPractice], [P07GardenerSeedEffect],
## [P07GardenerSeedFight]): the real natural pool and plantable tag, each piece's source, the pouch (3 a kind, four
## kinds, 12), what leaves the hand, 06P2 (the first two kinds eaten or cooked keep counting this chapter), 06P4 (3
## experience a kind tasted, four kinds, never back-filled), 06P1 (4 / 8 / 12 on the first effective heal), 06S1 (two
## different counted pieces, 24 the first time below half: full, exactly half, lethal; the kinds kept by 06P2 before
## and after), cancel, save and read back, undo, the five slots, the eight ids, the old path, and the practice leaving
## the uid counter, the global random stream and user:// alone.
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const K := preload("res://core/run/faith/p07_gardener_seed_cards.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")
const F := preload("res://core/run/faith/p07_gardener_seed_fight.gd")
const E := preload("res://core/run/faith/p07_gardener_seed_effect.gd")
const C := preload("res://core/run/faith/p07_gardener_seed_check.gd")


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


## The uids of the pieces of [param id] in hand
static func uids_of(p: P07GardenerSeedPractice, id: String) -> Array:
	var out: Array = []
	for q in p.held_pieces():
		if String(q["id"]) == id:
			out.append(int(q["uid"]))
	return out


static func ids_of(pouch: Dictionary) -> Array:
	var out: Array = []
	for row in pouch["rows"]:
		out.append(String(row["id"]))
	return out


static func run_pool(t: TestCase) -> void:
	var c := PT.pool_check()
	t.check(bool(c["ok"]), "each scripted find can come at its kind of point by the real standard search rules")
	t.eq(c["grove_plants"], ["datura_flower", "dried_herbs"], "the grove's own class has two plantable crops")
	t.check(bool(c["rows"]["dried_herbs"]["kind"]) and bool(c["rows"]["datura_flower"]["kind"]), "n1's two herbs are of the grove's own class")
	t.check(not bool(c["rows"]["black_bean"]["kind"]) and bool(c["rows"]["black_bean"]["share"]), "black beans come from the ordinary quarter of a grove search")
	t.check(not bool(c["rows"]["beast_hide"]["plant"]), "beast hide is not a crop")
	t.check(R.is_plant("black_bean") and R.is_plant("dried_herbs") and not R.is_plant("iron_ore"), "the real plantable tag")
	t.check(R.is_edible("honeydew") and not R.is_edible("black_bean"), "raw eating as a run has it: fruit yes, beans no")
	t.check(R.is_ingredient("black_bean") and not R.is_ingredient("dried_herbs"), "a dish takes ingredients")


static func run_source(t: TestCase) -> void:
	var p := P.open()
	t.eq(p.shield_now(), 0, "start: a bean and a pomelo brought along, a pear given: nothing counts")
	var rows := p.piece_rows()
	t.eq([rows[0]["why"], rows[1]["why"], rows[2]["why"]], [R.W_SOURCE, R.W_SOURCE, R.W_SOURCE], "brought along and given: source")
	t.eq(p.search("o1"), "", "an ordinary point")
	t.eq(p.shield_now(), 0, "a turnip from an ordinary point does not count")
	t.eq(p.piece_rows()[3]["why"], R.W_PLAIN, "why: an ordinary point")
	t.eq(p.buy("s1", ["cabbage"]), "", "an ordinary buy")
	t.eq(p.shield_now(), 0, "a bought cabbage does not count")
	t.eq(p.search("n1"), "", "a natural point")
	t.eq(ids_of(p.pouch()), ["dried_herbs", "datura_flower"], "the two herbs of the grove's own class count")
	t.eq(p.shield_now(), 6, "two kinds: 6")
	t.eq(p.search("n1"), P.X_SEARCHED, "searched already")
	t.eq(p.search("n5"), P.X_OTHER_CHAPTER, "a point of the next chapter")
	t.eq(p.search("s1"), P.X_NOT_SEARCH, "a shop is not searched")


static func run_table(t: TestCase) -> void:
	var p := P.open()
	t.eq(p.shield_now(), 0, "none: 0")
	p.search("n2")
	t.eq([p.pouch()["kinds"], p.shield_now()], [1, 3], "three black beans: one kind, 3")
	var own: Dictionary = p.piece_rows()[0]
	t.check(not bool(own["counts"]) and bool(own["kind"]), "the bean brought along does not count itself; its kind counts by the found ones")
	p.search("n3")
	t.eq([p.pouch()["kinds"], p.shield_now()], [4, 12], "beans, yam, scallion, honeydew: 12")
	p.search("n4")
	t.eq([p.pouch()["kinds"], p.shield_now()], [4, 12], "seven kinds: still four, 12")
	t.eq(p.pouch()["over"].size(), 3, "three kinds past the four")
	t.eq(p.piece_rows()[11]["why"], P.OVER, "the found pear past the four: over")


static func run_leave(t: TestCase) -> void:
	var p := P.open()
	p.search("n3")
	var yam := int(uids_of(p, "mountain_yam")[0])
	var scallion := int(uids_of(p, "long_scallion")[0])
	var honeydew := int(uids_of(p, "honeydew")[0])
	t.eq(p.shield_now(), 9, "yam, scallion, honeydew: 9")
	t.eq(p.sell(yam), "", "sell the yam")
	t.eq([p.shield_now(), p.gold()], [6, PT.GOLD + PT.SELL], "sold: 6, a coin in")
	t.eq(p.entrust(scallion), "", "entrust the scallion")
	t.eq(p.shield_now(), 3, "entrusted: 3")
	t.eq(p.drop(honeydew), "", "put the honeydew down")
	t.eq(p.shield_now(), 0, "on the ground: 0")
	t.eq(p.pick(honeydew), "", "the same honeydew picked up again")
	t.eq(p.shield_now(), 3, "it counts again, once")
	t.eq(p.pick(honeydew), P.X_NOT_ON_GROUND, "not on the ground any more")
	t.eq(p.sell(yam), R.X_GONE, "the yam is gone")
	p.drop(honeydew)
	p.end_chapter()
	t.eq(String(p.piece(honeydew)["gone"]), "left", "the next chapter: the ground stays behind")
	t.eq(p.shield_now(), 0, "and nothing of the last chapter counts")


static func run_eat(t: TestCase) -> void:
	var p := P.open()
	p.search("n2")
	var beans := uids_of(p, "black_bean")
	t.eq(beans, [1, 4, 5, 6], "the bean brought along (1) and three found (4, 5, 6)")
	t.eq(p.eat(4), R.X_NOT_EDIBLE, "a black bean is not eaten raw on the road")
	t.eq(p.cook(4), "", "but goes in a dish (a sample)")
	t.eq(p.shield_now(), 3, "one of three beans cooked: the kind still counts")
	t.eq(p.cook(5), "", "a second bean")
	t.eq(p.cook(6), "", "the last found bean")
	t.eq(p.shield_now(), 0, "no 06P2: the last found bean cooked, the kind is gone (the one brought along does not count)")
	t.eq(p.cook(1), "", "the bean brought along")
	t.eq(p.cook(99), R.X_NOT_HERE, "no such piece")
	t.eq(p.cook(1), R.X_GONE, "cooked already")


static func run_keep(t: TestCase) -> void:
	var none := P.open()
	var kept := P.open(["06P2"])
	for p in [none, kept]:
		p.search("n3")
		p.eat(int(uids_of(p, "honeydew")[0]))
	t.eq(none.shield_now(), 6, "no card: the only honeydew eaten, 6")
	t.eq(kept.shield_now(), 9, "06P2: the honeydew's kind still counts, 9")
	t.eq(R.reason_of(kept.pouch(), 0), "", "a kept kind has no piece")
	t.eq(String(kept.pouch()["rows"][2]["why"]), R.R_P2, "why: kept by 06P2")
	t.eq(R.kept(kept.record, 1), ["honeydew"], "the chapter's first kind kept")
	kept.search("n4")
	kept.eat(int(uids_of(kept, "red_berry_cluster")[0]))
	kept.eat(int(uids_of(kept, "mountain_pear")[1]))
	t.eq(R.kept(kept.record, 1), ["honeydew", "red_berry_cluster"], "only the first two kinds")
	t.check(not R.kind_counts(kept.pouch(), "mountain_pear"), "the third kind eaten is gone")
	var twice := P.open(["06P2"])
	twice.search("n2")
	twice.cook(int(uids_of(twice, "black_bean")[1]))
	t.eq(R.kept(twice.record, 1), ["black_bean"], "one of three beans cooked: the kind is kept")
	t.eq([twice.pouch()["kinds"], twice.pouch()["rows"][0]["why"]], [1, R.R_NATURAL], "and not counted twice: still the found beans, one kind")
	var own := P.open(["06P2"])
	own.eat(2)
	t.eq(R.kept(own.record, 1), [], "the pomelo brought along did not count: nothing kept")
	kept.end_chapter()
	t.eq(kept.shield_now(), 0, "the next chapter: last chapter's kept kinds do not count")
	var later := P.open()
	later.search("n3")
	later.eat(int(uids_of(later, "honeydew")[0]))
	t.eq(later.take("06P2"), "", "06P2 taken after the honeydew was eaten this chapter")
	t.eq(later.shield_now(), 9, "it counts the chapter's history (faithless all along)")


static func run_taste(t: TestCase) -> void:
	var p := P.open(["06P4"])
	p.search("n3")
	p.search("n4")
	p.eat(int(uids_of(p, "honeydew")[0]))
	t.eq(int(p.record["xp"]), 3, "06P4: honeydew tasted, 3")
	p.eat(2)
	t.eq(int(p.record["xp"]), 3, "the pomelo brought along: nothing")
	p.eat(int(uids_of(p, "red_berry_cluster")[0]))
	p.eat(int(uids_of(p, "mountain_pear")[1]))
	t.eq(int(p.record["xp"]), 9, "berries and the found pear: 9")
	t.eq(p.eat(int(uids_of(p, "mountain_pear")[0])), "", "the pear that was a gift")
	t.eq(int(p.record["xp"]), 9, "a gift: nothing")
	t.eq(R.tasted(p.record, 1), ["honeydew", "red_berry_cluster", "mountain_pear"], "three kinds tasted")
	var none := P.open()
	none.search("n3")
	none.eat(int(uids_of(none, "honeydew")[0]))
	none.take("06P4")
	t.eq(int(none.record["xp"]), 0, "taken after: never back-filled")
	var four := P.open(["06P4"]).record
	four["p4"] = {"1": ["a", "b", "c", "d"]}
	t.eq(R.taste(four, ["06P4"], {"id": "honeydew", "src": R.SRC_NATURAL}, true), 0, "four kinds this chapter: no fifth")
	t.eq(R.taste(P.open().record, [], {"id": "honeydew", "src": R.SRC_NATURAL}, true), 0, "not held: nothing")


static func run_mix(t: TestCase) -> void:
	t.eq([R.mix_extra(0), R.mix_extra(1), R.mix_extra(2), R.mix_extra(3), R.mix_extra(4), R.mix_extra(5)], [0, 0, 4, 8, 12, 12], "4 / 8 / 12, the highest only")
	var out := F.play("a1_mix")
	t.eq(out["heals"].size(), 2, "the salve and the extra")
	t.eq([out["heals"][0]["by"], out["heals"][0]["amount"]], ["item", fx(45.0)], "the salve heals 45")
	t.eq([out["heals"][1]["by"], out["heals"][1]["amount"]], ["mix", fx(12.0)], "four kinds: 12 more")
	t.eq(int(out["mix"]["after"]), fx(45.0), "after the salve's heal")
	t.eq(int(F.play("a1_mix_two")["mix"]["got"]), fx(4.0), "two kinds: 4")
	t.eq(F.play("a1_mix_one")["mix"], {}, "one kind: nothing")
	t.eq(F.healed(F.play("a1_mix", {"held": []}), "mix"), 0, "no card: nothing")
	var full := F.play("a1_mix_full")
	t.eq(full["fired"][0]["key"], F.SALVE_FULL, "the constructed salve went off")
	t.eq(int(full["fired"][0]["t"]), fx(1.0), "at 1 s, at full Health")
	t.eq(int(full["heals"][0]["t"]), fx(6.0), "it healed nothing: the first heal is the real salve at 6 s")
	t.eq(int(full["mix"]["t"]), fx(6.0), "06P1 waited for it")
	t.eq(int(full["mix"]["got"]), fx(12.0), "and gave 12")


static func run_soup(t: TestCase) -> void:
	var p := P.open(["06S1"])
	p.search("n2")
	p.search("n3")
	var beans := uids_of(p, "black_bean")
	var yam := int(uids_of(p, "mountain_yam")[0])
	t.eq(R.soup_why(p.record, [], int(beans[1]), yam), R.X_NOT_HELD, "not held")
	t.eq(R.soup_why(p.record, p.held(), int(beans[1]), int(beans[2])), R.X_SAME, "two beans: refused")
	t.eq(R.soup_why(p.record, p.held(), 2, yam), R.X_NOT_COUNTED, "the pomelo brought along does not count")
	t.eq(R.soup_why(p.record, p.held(), yam, yam), R.X_NOT_HERE, "one piece twice")
	var before := p.to_dict()
	var refused := p.fight({"soup": [int(beans[1]), int(beans[2])]})
	t.eq(refused["why"], R.X_SAME, "a fight with that soup is refused")
	t.eq(p.to_dict(), before, "and nothing changed")
	var look := p.soup_look(int(beans[1]), yam)
	t.eq(look["why"], "", "a bean and the yam")
	t.eq(look["diff"]["lose"], ["mountain_yam"], "preview: the yam's kind would go")
	t.eq(p.to_dict(), before, "a preview changes nothing (not confirming is the cancel)")
	var out := F.play("a1_soup")
	t.eq(out["heals"], [{"t": fx(2.0), "amount": fx(24.0), "by": "soup"}], "160 then 100, below half: 24")
	t.eq(int(out["soup"]["hp"]), fx(100.0), "at 100 of 220")
	t.eq(F.play("a1_soup_half")["soup"], {}, "exactly half (110): nothing")
	t.eq(int(F.play("a1_soup_half")["my_hp"]), fx(110.0), "the fight ends at 110")
	t.eq(F.play("a1_soup_full")["soup"], {}, "full: nothing")
	var dead := F.play("a1_soup_lethal")
	t.eq([dead["soup"]["act"], dead["heals"]], [E.A_SOUP_DEAD, []], "straight to 0: nothing")
	var both := F.play("a1_soup_mix")
	t.eq([both["heals"][0]["by"], both["heals"][1]["by"], both["heals"][2]["by"]], ["soup", "mix", "item"], "the soup is the first heal: 06P1 rides on it, the salve gets nothing more")
	t.eq(int(both["mix"]["got"]), fx(8.0), "three kinds: 8")


static func run_soup_keep(t: TestCase) -> void:
	var none := P.open(["06S1"])
	var kept := P.open(["06S1", "06P2"])
	for p in [none, kept]:
		p.search("n3")
		p.fight({"soup": [int(uids_of(p, "mountain_yam")[0]), int(uids_of(p, "honeydew")[0])]})
	t.eq(none.record["fights"][0]["kinds"], 1, "the soup took the yam and the honeydew: one kind left")
	t.eq(none.record["fights"][0]["shield"], 3, "3")
	t.eq(kept.record["fights"][0]["kinds"], 3, "06P2: a dish keeps both kinds: 3")
	t.eq(kept.record["fights"][0]["kept"], ["mountain_yam", "honeydew"], "both kept")
	t.eq(int(kept.record["fights"][0]["soup"]), 24, "the soup plays in that fight")
	t.eq(String(kept.piece(int(kept.record["uses"][0]["uids"][0]))["gone"]), "soup", "the pieces are gone into the soup")
	t.eq(kept.record["uses"][0]["card"], "06S1", "one use recorded")


static func run_practice_fight(t: TestCase) -> void:
	var p := P.open(["06P1"])
	p.search("n2")
	p.search("n3")
	var f := p.fight()
	t.eq(f["plan"], {"kinds": 4, "shield": 12, "p1": 12, "soup": 0}, "the fight takes the pouch now")
	t.eq(F.shield_total(f["out"]), fx(12.0), "the shield took 12")
	t.eq(int(f["out"]["mix"]["got"]), fx(12.0), "the salve's heal got 12 more")
	t.eq(p.record["fights"][0]["mix"], fx(12.0), "recorded")


static func run_cards(t: TestCase) -> void:
	var picks: Array = []
	t.eq(K.take(picks, "06P1", false), K.T_NOT_FAITHLESS, "a god chosen: no card")
	for c in ["06P1", "06P2", K.GENERIC, "06S1", "06S2"]:
		t.eq(K.take(picks, c), "", "take %s" % c)
	t.eq(K.take(picks, "06S3"), K.T_NO_SLOT, "five slots spent")
	t.eq(K.take([{"slot": 6, "card": "06P1"}], "06P1"), K.T_TAKEN, "no card twice")
	t.eq(K.take([], "07P1"), K.T_UNKNOWN, "not one of the eight")
	t.eq(K.trip(K.TRIP_EAT).map(func(x: Dictionary) -> int: return int(x["slot"])), [6, 12, 18, 24, 30], "the slots in order")
	var both := K.held_of(K.trip(K.TRIP_EAT)) + K.held_of(K.trip(K.TRIP_KEEP))
	both.sort()
	t.eq(both, K.ALL, "the two trips cover all eight")
	t.eq(K.offer(K.trip(K.TRIP_EAT)), [] as Array[String], "a full trip offers nothing")


static func run_save(t: TestCase) -> void:
	var p := P.open(["06P2", "06S1"])
	p.search("n2")
	p.search("n3")
	p.eat(int(uids_of(p, "honeydew")[0]))
	p.drop(int(uids_of(p, "mountain_yam")[0]))
	var back := P.round_trip(p)
	t.eq(back.to_dict(), p.to_dict(), "read back: the same")
	t.eq(back.shield_now(), p.shield_now(), "the same shield")
	t.eq(back.pick(int(p.record["grounds"]["n3"][0])), "", "the piece on the ground can be picked up after reading back")
	var u := p.undone()
	t.eq(u.acts.size(), p.acts.size() - 1, "undo: one act less")
	t.check(not u.piece(int(uids_of(u, "mountain_yam")[0])).is_empty(), "the yam is in hand again")
	t.eq(u.shield_now(), 12, "undo: beans, yam, scallion and the kept honeydew, 12")


static func run_eight(t: TestCase) -> void:
	var e := C.eight_ids(true)
	t.eq(e["expected"], K.ALL, "eight ids expected")
	t.eq(e["diff"], [] as Array[String], "the diff of expected and tested is empty")
	for r in e["rows"]:
		t.check(bool(r["held_same"]), "%s: held but not used = no card (%d / %d)" % [r["card"], int(r["none_unused"]), int(r["held_unused"])])
		t.check(bool(r["used_differs"]), "%s: used differs (%d / %d)" % [r["card"], int(r["none_used"]), int(r["used"])])


static func run_old(t: TestCase) -> void:
	t.eq(E.rule_for({}), null, "nothing plays: no rule (the old path)")
	t.eq(E.rule_for({"shield": 0, "p1": 0, "soup": 0}), null, "all zero: no rule")
	var plain := F.play("a1_none")
	t.eq(plain["lines"], [], "no kind, no card: nothing said")
	t.eq(plain["heals"], [{"t": fx(7.5), "amount": fx(45.0), "by": "item"}], "the salve heals on its own")


static func run_clean(t: TestCase) -> void:
	var files := _user_files()
	var next := ItemInstance._next_uid
	seed(20261216)
	var want := randi()
	seed(20261216)
	for s in F.SCENE_ORDER:
		F.play(s)
	var p := P.open(["06P1", "06S1"])
	p.search("n2")
	p.search("n3")
	p.fight({"soup": [int(uids_of(p, "mountain_yam")[0]), int(uids_of(p, "black_bean")[1])]})
	P.round_trip(p)
	C.eight_ids(true)
	t.eq(randi(), want, "the practice does not touch the global random stream")
	t.eq(ItemInstance._next_uid, next, "the uid counter is put back")
	t.eq(_user_files(), files, "user:// is untouched")
