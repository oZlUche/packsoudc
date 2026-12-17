## MOD-22 鉴宝预查与鉴定分别停用：两个独立键 [Mod22AppraiserKeys]，门控 [Mod22AppraiserGate] 架在 L2-12 演练服务前。
## A1 预查：关后新预查拒绝、不扣次、不写记录；已有记录随原实例；同名替换不继承；换装照常；对照 T32 四态。
## A2 鉴定：关后不抽、不占次；已揭晓待选照原件原槽收尾一次；待选限制优先；非法序号、无卡、单选项、两次读回、换章、旧单重发、开关恢复。
extends RefCounted

const K := preload("res://core/run/mod_22/mod22_appraiser_keys.gd")
const G := preload("res://core/run/mod_22/mod22_appraiser_gate.gd")
const P := preload("res://core/run/faith/p07_appraiser_check_practice.gd")
const R := preload("res://core/run/faith/p07_appraiser_check.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")

const P_CARDS: Array[String] = ["08P1", "08P3"]
const S_CARDS: Array[String] = ["08S1", "08S2", "08S3"]


static func _res(check: Variant = null, appraise: Variant = null, dev: Dictionary = {}) -> Dictionary:
	var cfg := {}
	if check != null:
		cfg[K.CHECK_KEY] = check
	if appraise != null:
		cfg[K.APPRAISE_KEY] = appraise
	return K.resolve(cfg, dev)


static func _plan(p: P07AppraiserCheckPractice) -> Array:
	var pl := p.plan()
	return [int(pl["shield"]), int(pl["pct"]), (pl["p1"]["rows"] as Array).duplicate(), (pl["p3"]["rows"] as Array).duplicate()]


static func _user_files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func run_keys(t: TestCase) -> void:
	var none := K.resolve({})
	t.eq([K.on(none, K.CHECK_KEY), K.on(none, K.APPRAISE_KEY)], [true, true], "not set: as before (on)")
	var r := _res(false, "yes")
	t.eq([K.on(r, K.CHECK_KEY), K.why(r, K.CHECK_KEY)], [false, K.WHY_CFG_OFF], "check set false")
	t.eq([K.on(r, K.APPRAISE_KEY), K.why(r, K.APPRAISE_KEY)], [false, K.WHY_BAD], "a bad value stops only that key")
	var b := _res(1, null)
	t.eq([K.on(b, K.CHECK_KEY), K.on(b, K.APPRAISE_KEY)], [false, true], "bad check value leaves appraise on")
	var d := _res(null, null, {K.APPRAISE_KEY: false})
	t.eq([K.on(d, K.CHECK_KEY), K.on(d, K.APPRAISE_KEY), K.why(d, K.APPRAISE_KEY)], [true, false, K.WHY_DEV_OFF], "dev override closes")
	var up := _res(false, null, {K.CHECK_KEY: true})
	t.eq(K.on(up, K.CHECK_KEY), false, "dev override cannot open")
	var junk := _res(null, null, {K.CHECK_KEY: "x"})
	t.eq([K.on(junk, K.CHECK_KEY), junk["keys"][K.CHECK_KEY]["notes"]], [true, [K.NOTE_DEV_BAD]], "a bad dev value is noted, ignored")
	t.eq(K.resolve("nope")["keys"].size(), 2, "not a dictionary: both on")


## T32's four states, through the gate with both keys on = straight service; with check off the last precheck is refused
static func run_t32_states(t: TestCase) -> void:
	var on := _res()
	var off := _res(false)
	var direct := P.open(P_CARDS, {"cat": "numeric"})
	var gated := P.open(P_CARDS, {"cat": "numeric"})
	var shut := P.open(P_CARDS, {"cat": "numeric"})
	var rows: Array = []
	for key in ["sw_a", "sw_b", "mail"]:
		direct.check(direct.uid_of(key), [0])
		t.eq(G.check(gated, on, gated.uid_of(key), [0]), R.X_OK, "on: precheck %s" % key)
		shut.check(shut.uid_of(key), [0])
	rows.append(_plan(direct))
	t.eq(_plan(gated), rows[0], "before: same as the service")
	for p: P07AppraiserCheckPractice in [direct, gated, shut]:
		p.process(p.uid_of("sw_a"))
	rows.append(_plan(direct))
	t.eq(_plan(gated), rows[1], "processed: same")
	for p: P07AppraiserCheckPractice in [direct, gated, shut]:
		p.next_chapter()
		p.unequip(p.uid_of("sw_a"))
		p.equip(p.uid_of("sw_c"))
	rows.append(_plan(direct))
	t.eq(_plan(gated), rows[2], "swapped: same")
	t.eq(_plan(shut), rows[2], "check off later: records made while on stay with their pieces")
	direct.check(direct.uid_of("sw_c"), [0])
	t.eq(G.check(gated, on, gated.uid_of("sw_c"), [0]), R.X_OK, "on: precheck the new sword")
	rows.append(_plan(direct))
	t.eq(_plan(gated), rows[3], "checked: same")
	t.check(rows[3] != rows[2], "the precheck of the new sword changes the plan (the four states differ)")
	var before := G.facts(shut)
	t.eq(G.check(shut, off, shut.uid_of("sw_c"), [0]), G.WHY_CHECK_OFF, "off: the new sword's precheck refused")
	t.eq(G.facts(shut), before, "nothing spent, nothing written, no act")
	t.eq(_plan(shut), rows[2], "the same-named new sword inherits nothing: still the swapped state")


static func run_check_off(t: TestCase) -> void:
	var off := _res(false, null)
	var p := P.open(P_CARDS, {"cat": "numeric"})
	var a := p.uid_of("sw_a")
	t.eq(G.check(p, _res(), a, [0]), R.X_OK, "while on: precheck A")
	var hist := G.facts(p)
	var look := G.check_look(p, off, p.uid_of("sw_b"), [0])
	t.eq([look["why"], look["cost"]], [G.WHY_CHECK_OFF, 0], "the look shows the reason and no cost")
	t.eq(G.check(p, off, p.uid_of("sw_b"), [0]), G.WHY_CHECK_OFF, "a new precheck refused")
	t.eq(G.check(p, off, a, [0]), G.WHY_CHECK_OFF, "a look again refused too (Codex question)")
	t.eq(G.facts(p), hist, "left, records and acts unchanged")
	t.eq(R.seen_slots(p.record, a), [0], "A's old record kept")
	t.eq([p.unequip(a), p.equip(a), p.process(p.uid_of("sw_b")), p.set_layout("edge")], [R.X_OK, R.X_OK, R.X_OK, p.set_layout("edge")], "equip, unequip, process, layout as usual")
	t.eq(p.next_chapter(), R.X_OK, "the chapter moves on")
	t.eq(R.seen_slots(p.record, a), [0], "the old record survives the chapter")
	# a bad (non-precheck) reason still comes from the service when the key is on
	t.eq(G.check(p, _res(), p.uid_of("short"), [0]), R.X_NO_SLOT, "on: the service's own reasons")
	t.eq(G.check(p, _res(false), p.uid_of("short"), [0]), G.WHY_CHECK_OFF, "off: the key's reason comes first")
	# appraise off does not stop prechecks
	var q := P.open(P_CARDS, {"cat": "numeric"})
	t.eq(G.check(q, _res(true, false), q.uid_of("sw_a"), [0]), R.X_OK, "appraise off, check on: precheck works")


static func run_appraise_off(t: TestCase) -> void:
	var off := _res(null, false)
	var p := P.open(S_CARDS)
	var u := p.uid_of("sw_a")
	var before := G.facts(p)
	var look := G.appraise_look(p, off, u, 0, {"s2": true})
	t.eq([look["why"], look["n"]], [G.WHY_APPRAISE_OFF, 0], "the look: reason, nothing to draw")
	t.eq(G.appraise(p, off, u, 0, {"s2": true}), G.WHY_APPRAISE_OFF, "the appraisal refused")
	t.eq(G.facts(p), before, "no draw, the trip's one appraisal not spent")
	t.eq(p.appraise_state(), A.ST_IDLE, "still idle")
	t.eq(G.appraise_take(p, off, 0), p.appraise_take(0), "nothing to take: the service's reason")
	t.eq(G.appraise(p, _res(), u, 0, {"s2": true}), R.X_OK, "switched back on: the same trip may appraise")
	var fresh := P.open(S_CARDS)
	fresh.appraise(u, 0, {"s2": true})
	t.eq(A.shown(p.record), A.shown(fresh.record), "the draw stream is untouched by the refusals before it")
	t.eq(G.check(p, _res(), p.uid_of("sw_b"), [0]), A.X_PENDING, "a waiting result comes first, even for prechecks")
	t.eq(G.check(p, _res(false), p.uid_of("sw_b"), [0]), A.X_PENDING, "and before the key's reason")


static func run_reveal_then_off(t: TestCase) -> void:
	var off := _res(null, false)
	var p := P.open(S_CARDS)
	var u := p.uid_of("sw_a")
	t.eq(G.appraise(p, _res(), u, 0, {"s2": true}), R.X_OK, "revealed while on")
	var shown := A.shown(p.record)
	t.eq(G.appraise(p, off, u, 0), A.X_PENDING, "turned off: no redraw (the wait comes first)")
	t.eq(G.appraise_look(p, off, u, 0)["why"], p.appraise_look(u, 0)["why"], "the look still shows the service's wait")
	t.eq(G.appraise_take(p, off, 5), A.X_PICK, "an illegal index refused")
	t.eq(A.shown(p.record), shown, "the same two still waiting")
	var twin := A.identity(p.piece(p.uid_of("sw_c")))
	t.eq(G.appraise_take(p, off, 1), R.X_OK, "taken once, after turning off")
	var me := A.identity(p.piece(u))
	t.eq([me["rolls"][0], me["proc"]], [shown[1], 1], "on the original piece and slot, in the shown order")
	t.eq(A.identity(p.piece(p.uid_of("sw_c"))), twin, "the same-named other piece untouched")
	t.eq(G.appraise_take(p, off, 0), p.appraise_take(0), "a second take: the service refuses")
	t.eq(p.appraise_state(), A.ST_DONE, "done")
	t.eq(G.appraise(p, _res(), p.uid_of("sw_b"), 0), A.X_USED, "on again: no refund")
	# keep after off
	var k := P.open(S_CARDS)
	G.appraise(k, _res(), u, 0)
	var orig := A.identity(k.piece(u))
	t.eq(G.appraise_take(k, off, -1), R.X_OK, "kept the original after turning off")
	t.eq(A.identity(k.piece(u)), orig, "the piece as it was")
	t.eq(k.appraise_state(), A.ST_REFUSED, "08S3 held: a refusal is open")
	t.eq(G.appraise_other(k, off, k.uid_of("sw_c"), 0), G.WHY_APPRAISE_OFF, "08S3 another look is a new draw: refused")
	t.eq(G.appraise_end(k, off), R.X_OK, "closing the refusal works")
	t.eq(k.appraise_state(), A.ST_DONE, "closed")


static func run_contrast(t: TestCase) -> void:
	var on := _res()
	var off := _res(null, false)
	var u := P.open([]).uid_of("sw_a")
	# no card
	var bare := P.open([])
	t.eq(G.appraise_look(bare, on, u, 0, {"s2": true})["why"], R.X_NOT_HELD, "no 08S2 held: the service's reason")
	t.eq(G.appraise_look(bare, off, u, 0, {"s2": true})["why"], G.WHY_APPRAISE_OFF, "off: the key's reason first")
	# only one option
	var one := P.open(S_CARDS)
	t.eq(G.appraise(one, on, one.uid_of("sw_b"), 1, {"s2": true}), A.X_S2_FEW, "one option: 08S2 refused by the service")
	t.eq(G.appraise(one, off, one.uid_of("sw_b"), 1, {"s2": true}), G.WHY_APPRAISE_OFF, "off: the key's reason")
	# two read-backs keep the wait
	var p := P.open(S_CARDS)
	G.appraise(p, on, u, 0, {"s2": true})
	var back := p.round_trip().round_trip()
	t.eq(back.to_dict(), p.to_dict(), "two read-backs: the same")
	t.eq(G.appraise(back, off, u, 0), A.X_PENDING, "read back, off: still the wait")
	t.eq(G.appraise_take(back, off, 0), R.X_OK, "read back, off: the take once")
	# chapter change gives nothing back
	var c := P.open(S_CARDS)
	G.appraise(c, on, u, 0)
	G.appraise_take(c, on, 0)
	c.next_chapter()
	t.eq(G.appraise(c, on, c.uid_of("sw_b"), 0), A.X_USED, "next chapter: nothing back")
	t.eq(G.appraise(c, off, c.uid_of("sw_b"), 0), G.WHY_APPRAISE_OFF, "off: the key's reason first")
	# a stale request
	var s := P.open(P_CARDS, {"cat": "numeric"})
	var req := G.request(s, "check", [s.uid_of("sw_a"), [0]])
	t.eq(G.submit(s, on, req), R.X_OK, "a fresh request goes through")
	var hist := G.facts(s)
	t.eq(G.submit(s, on, req), G.WHY_STALE, "sent again: stale")
	var old := G.request(s, "check", [s.uid_of("sw_b"), [0]])
	var rb := s.round_trip()
	t.eq(rb.unequip(rb.uid_of("sw_a")), R.X_OK, "another act after the read-back")
	t.eq(G.submit(rb, on, old), G.WHY_STALE, "an old request after another act and a read-back: stale")
	t.eq(G.facts(s), hist, "nothing written by the refusals")
	t.eq(G.submit(s, on, {"kind": "nope", "args": [], "at": s.acts.size(), "ch": s.chapter()}), G.WHY_KIND, "unknown kind")
	var ch := G.request(s, "check", [s.uid_of("sw_b"), [0]])
	ch["ch"] = 9
	t.eq(G.submit(s, on, ch), G.WHY_STALE, "a request from another chapter: stale")
	t.eq(G.submit(s, off, G.request(s, "appraise", [s.uid_of("sw_a"), 0])), G.WHY_APPRAISE_OFF, "a fresh request still meets the key")
	# switch restored: off then on gives the same as never off
	var x := P.open(S_CARDS)
	var y := P.open(S_CARDS)
	G.appraise(x, off, u, 0)
	G.check(x, _res(false), u, [0])
	G.appraise(x, on, u, 0)
	G.appraise(y, on, u, 0)
	t.eq(x.to_dict(), y.to_dict(), "off then restored: the same as never turned off")


## The same seed, the four on/off combinations: the draws and files never move
static func run_four_combos(t: TestCase) -> void:
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	var seed0 := randi()
	seed(77)
	var g0 := randi()
	seed(77)
	var outs := {}
	for c in [true, false]:
		for a in [true, false]:
			var res := _res(c, a)
			var p := P.open(["08P1", "08S2"], {"cat": "numeric", "seed": 4242})
			var w1 := G.check(p, res, p.uid_of("sw_a"), [0])
			var w2 := G.appraise(p, res, p.uid_of("sw_b"), 0, {"s2": true})
			outs["%s/%s" % [c, a]] = [w1, w2, p.left(), A.shown(p.record)]
	t.eq(randi(), g0, "the global random stream untouched")
	t.eq(ItemInstance._next_uid, uid0, "the uid counter untouched")
	t.eq(_user_files(), files, "user:// untouched")
	t.eq(outs["true/true"][3], outs["false/true"][3], "appraise result does not depend on the check key")
	t.eq([outs["true/false"][1], outs["false/false"][1]], [G.WHY_APPRAISE_OFF, G.WHY_APPRAISE_OFF], "appraise off: refused")
	t.eq([outs["false/true"][0], outs["false/false"][0]], [G.WHY_CHECK_OFF, G.WHY_CHECK_OFF], "check off: refused")
	t.eq([outs["true/true"][2], outs["true/false"][2], outs["false/true"][2], outs["false/false"][2]], [2, 2, 3, 3], "only a precheck spends a precheck")
	seed(seed0)
