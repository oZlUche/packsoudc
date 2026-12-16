## P07-L2-11 A2 "which kind gets the room" ([P07GardenerSeed], [P07GardenerSeedPractice]): 06P3 (the first two
## kinds found by hand at ordinary points count while carried), 06S2 (one crop gathered this chapter handed on at its
## end, counted next chapter while still carried, never the same piece twice in a row), 06S3 (one plantable of an
## ordinary deal, only the last borrowed soil counts), 06S4 (one fresh natural find given up for a carried other kind,
## one at a time), each with the old target that would lapse and the cancel before confirming; selling, entrusting,
## the same piece picked up again, reading back, the next chapter and the four kinds' cap.
extends RefCounted

const R := preload("res://core/run/faith/p07_gardener_seed.gd")
const PT := preload("res://core/run/faith/p07_gardener_seed_points.gd")
const P := preload("res://core/run/faith/p07_gardener_seed_practice.gd")


static func uids_of(p: P07GardenerSeedPractice, id: String) -> Array:
	var out: Array = []
	for q in p.held_pieces():
		if String(q["id"]) == id:
			out.append(int(q["uid"]))
	return out


static func last(p: P07GardenerSeedPractice, id: String) -> int:
	var u := uids_of(p, id)
	return int(u[u.size() - 1]) if not u.is_empty() else 0


static func why_of(p: P07GardenerSeedPractice, id: String) -> String:
	for row in p.pouch()["rows"]:
		if String(row["id"]) == id:
			return String(row["why"])
	return ""


static func run_transplant(t: TestCase) -> void:
	var none := P.open()
	var p := P.open(["06P3"])
	for q in [none, p]:
		q.search("o1")
		q.search("o2")
	t.eq(none.shield_now(), 0, "no card: ordinary finds do not count")
	t.eq(R.plain_first(p.record, 1), ["turnip", "cabbage"], "the first two crop kinds from ordinary points (iron ore is no crop)")
	t.eq(p.shield_now(), 6, "06P3: turnip and cabbage, 6")
	t.eq(why_of(p, "turnip"), R.R_P3, "why: transplant")
	t.check(not R.kind_counts(p.pouch(), "mint_bundle"), "the third kind (mint) does not")
	t.eq(p.sell(last(p, "turnip")), "", "sell the turnip")
	t.eq(p.shield_now(), 3, "carried only: 3")
	var cab := last(p, "cabbage")
	t.eq(p.drop(cab), "", "put the cabbage down")
	t.eq(p.shield_now(), 0, "0")
	t.eq(p.pick(cab), "", "the same cabbage picked up again")
	t.eq(p.shield_now(), 3, "it counts once again")
	p.buy("m1", ["cabbage"])
	t.eq(p.pouch()["rows"][0]["uids"], [cab], "a bought cabbage adds no piece to the counted kind")
	var later := P.open()
	later.search("o1")
	later.take("06P3")
	t.eq(later.shield_now(), 3, "taken after the search: the chapter's history counts (faithless all along)")
	later.end_chapter()
	later.search("o3")
	t.eq(R.plain_first(later.record, 2), ["bitter_endive", "coarse_wheat_bundle"], "a new chapter, new first two")
	t.eq(later.shield_now(), 6, "the turnip of chapter 1 no longer counts; the two of chapter 2 do")


static func run_hand_on(t: TestCase) -> void:
	var p := P.open(["06S2"])
	p.search("n3")
	p.search("o1")
	var dew := last(p, "honeydew")
	t.eq(R.hand_on_why(p.record, [], dew), R.X_NOT_HELD, "not held")
	t.eq(R.hand_on_why(p.record, p.held(), 3), R.X_NOT_THIS, "the pear that was a gift: not gathered this chapter")
	t.eq(R.hand_on_why(p.record, p.held(), last(p, "turnip")), R.X_NOT_THIS, "an ordinary find: not a counted crop")
	t.eq(R.hand_on_why(p.record, p.held(), last(p, "iron_ore")), R.X_NOT_PLANT, "iron ore: not a crop")
	var look := p.hand_on_look(dew)
	t.eq(look["why"], "", "the honeydew")
	t.eq(int(look["next"]["shield"]), 3, "preview: next chapter, the honeydew alone counts, 3")
	var before := p.to_dict()
	t.eq(p.to_dict(), before, "a preview changes nothing (not confirming is the cancel)")
	t.eq(p.end_chapter(dew), "", "the chapter ends, the honeydew handed on")
	t.eq([p.chapter(), p.shield_now()], [2, 3], "chapter 2: 3")
	t.eq(why_of(p, "honeydew"), R.R_S2, "why: handed on")
	t.eq(p.record["uses"][0]["card"], "06S2", "one use")
	var q := P.round_trip(p)
	t.eq(q.shield_now(), 3, "read back: still 3")
	q.entrust(dew)
	t.eq(q.shield_now(), 0, "entrusted: 0")
	p.search("n5")
	t.eq(R.hand_on_why(p.record, p.held(), dew), R.X_AGAIN, "the same honeydew cannot be handed on twice in a row")
	var pomelo := last(p, "honey_pomelo")
	t.eq(p.end_chapter(pomelo), "", "chapter 2 ends, the pomelo found in chapter 2 handed on")
	t.eq(p.shield_now(), 3, "chapter 3: the pomelo; the honeydew no more")
	t.eq(why_of(p, "honey_pomelo"), R.R_S2, "why: handed on")
	t.eq(p.end_chapter(0), P.X_LAST, "the practice has three chapters")
	var none := P.open()
	none.search("n3")
	t.eq(none.end_chapter(last(none, "honeydew")), R.X_NOT_HELD, "no card: refused, the chapter stays")
	t.eq(none.chapter(), 1, "chapter 1 still")


static func run_soil(t: TestCase) -> void:
	var p := P.open(["06S3"])
	t.eq(p.soil(1), R.X_NO_EVENT, "no deal open")
	t.eq(p.buy("m1", ["black_bean", "iron_ore"]), "", "a deal: a black bean and iron ore")
	t.eq(p.gold(), PT.GOLD - 2 * PT.PRICE, "paid as usual")
	var bean := last(p, "black_bean")
	var ore := last(p, "iron_ore")
	t.eq(p.soil_look(ore)["why"], R.X_NOT_PLANT, "iron ore: not a crop")
	t.eq(p.soil_look(1)["why"], R.X_NOT_HERE, "the bean brought along is not of this deal")
	var before := p.to_dict()
	var look := p.soil_look(bean)
	t.eq([look["why"], look["diff"]["gain"], look["lapse"]], ["", ["black_bean"], 0], "preview: the bean would count, nothing lapses")
	t.eq(p.to_dict(), before, "the preview changes nothing (cancel)")
	t.eq(p.soil(bean), "", "borrowed soil on the bean")
	t.eq([p.shield_now(), why_of(p, "black_bean")], [3, R.R_S3], "3, why: borrowed soil")
	t.eq(p.soil(bean), R.X_USED, "once a deal")
	t.eq(p.buy("m1", ["honey_pomelo"]), "", "a second deal")
	var pomelo := last(p, "honey_pomelo")
	var swap := p.soil_look(pomelo)
	t.eq([swap["lapse"], swap["diff"]["lose"], swap["diff"]["gain"]], [bean, ["black_bean"], ["honey_pomelo"]], "preview names the bean that would lapse")
	t.eq(p.soil(pomelo), "", "borrowed soil on the pomelo")
	t.eq(p.shield_now(), 3, "only the last one counts")
	t.check(not R.kind_counts(p.pouch(), "black_bean"), "the bean no more")
	t.eq(p.drop(pomelo), "", "the pomelo put down")
	t.eq(p.shield_now(), 0, "not carried: 0")
	t.eq(p.pick(pomelo), "", "picked up again")
	t.eq(p.shield_now(), 3, "counts again")
	t.eq(p.sell(pomelo), "", "sold")
	t.eq(p.shield_now(), 0, "sold: 0")
	p.buy("m1", ["cabbage"])
	p.go("n1")
	t.eq(p.soil(last(p, "cabbage")), R.X_NO_EVENT, "another action closed the deal")
	p.buy("m1", ["cabbage"])
	p.soil(last(p, "cabbage"))
	p.end_chapter()
	t.eq(p.shield_now(), 0, "the next chapter: borrowed soil was for its chapter only")


static func run_graft(t: TestCase) -> void:
	var p := P.open(["06S4"])
	p.search("o1")
	t.eq(p.graft_look(last(p, "turnip"), 3)["why"], R.X_NO_EVENT, "an ordinary point opens no harvest")
	p.search("n2")
	var beans := uids_of(p, "black_bean")
	t.eq(p.graft_look(int(beans[0]), 3)["why"], R.X_NOT_HERE, "the bean brought along was not just found")
	t.eq(p.graft_look(int(beans[1]), int(beans[0]))["why"], R.X_SAME, "a bean for a bean: the same kind")
	t.eq(p.graft_look(int(beans[1]), int(beans[2]))["why"], R.X_NOT_HERE, "a fresh one cannot be the kept one")
	var before := p.to_dict()
	var look := p.graft_look(int(beans[1]), 3)
	t.eq([look["why"], look["diff"]["gain"], int(look["after"]["shield"])], ["", ["mountain_pear"], 6], "preview: a bean given up, the pear that was a gift counts, 6")
	t.eq(p.to_dict(), before, "the preview changes nothing (cancel)")
	t.eq(p.graft(int(beans[1]), 3), "", "grafted")
	t.eq([p.shield_now(), why_of(p, "mountain_pear")], [6, R.R_S4], "6, why: grafted")
	t.eq(String(p.piece(int(beans[1]))["gone"]), "given", "the given-up bean is gone")
	t.eq(p.graft(int(beans[2]), 2), R.X_USED, "once a harvest")
	p.search("n1")
	var herbs := last(p, "dried_herbs")
	var datura := last(p, "datura_flower")
	t.eq(p.graft_look(herbs, 3)["why"], R.X_COUNTED, "the pear is the graft already")
	t.eq(p.graft_look(herbs, 1)["why"], R.X_COUNTED, "the bean brought along: its kind counts by the found beans")
	var swap := p.graft_look(datura, 2)
	t.eq([swap["why"], swap["lapse"], swap["diff"]["lose"], swap["diff"]["gain"]], ["", 3, ["datura_flower", "mountain_pear"], ["honey_pomelo"]], "preview: the pear would lapse, the datura go, the pomelo count")
	t.eq(p.graft(datura, 2), "", "grafted again: one at a time")
	t.eq(p.record["s4"]["uid"], 2, "only the pomelo")
	t.check(not R.kind_counts(p.pouch(), "mountain_pear"), "the pear no more")
	t.eq(p.shield_now(), 9, "beans, herbs, pomelo: 9")
	p.end_chapter()
	t.eq(p.shield_now(), 0, "the next chapter: grafting was for its chapter only")


static func run_cap(t: TestCase) -> void:
	var p := P.open(["06P3", "06S3", "06S4"])
	p.search("n2")
	p.search("n3")
	t.eq(p.pouch()["kinds"], 4, "four natural kinds")
	p.search("o1")
	p.buy("m1", ["honey_pomelo"])
	p.soil(last(p, "honey_pomelo"))
	var bag := p.pouch()
	t.eq([bag["kinds"], bag["shield"]], [4, 12], "transplant and borrowed soil on top: still four, 12")
	t.eq(bag["over"], [{"id": "turnip", "why": R.R_P3}, {"id": "honey_pomelo", "why": R.R_S3}], "both past the four")
	p.sell(last(p, "mountain_yam"))
	t.eq(R.kind_counts(p.pouch(), "turnip"), true, "the yam sold: the turnip moves in")
	t.eq(p.shield_now(), 12, "still 12")


static func run_read_back(t: TestCase) -> void:
	var p := P.open(["06P3", "06S2", "06S3", "06S4"])
	p.search("n2")
	p.graft(int(uids_of(p, "black_bean")[2]), 3)
	p.search("o1")
	p.buy("m1", ["honey_pomelo"])
	p.soil(last(p, "honey_pomelo"))
	p.end_chapter(int(uids_of(p, "black_bean")[1]))
	var back := P.round_trip(p)
	t.eq(back.to_dict(), p.to_dict(), "read back after four card uses and a chapter: the same")
	t.eq(back.pouch(), p.pouch(), "the same pouch")
	var u := p.undone()
	t.eq(u.chapter(), 1, "undo the chapter's end: chapter 1")
	t.eq(u.shield_now(), 12, "beans, the grafted pear, turnip, the pomelo: 12")
	t.eq(u.end_chapter(int(uids_of(u, "black_bean")[1])), "", "and the end can be done again")
	t.eq(u.to_dict()["record"]["pieces"], p.to_dict()["record"]["pieces"], "to the same pieces")
