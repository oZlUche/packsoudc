## MOD-28 眼力选件与首件预告：两键 [Mod28TheftKeys]，门控 [Mod28TheftRules] 架在 L2-15 原池与按手偷取前。
## A1 可见：暗记预告关时不给档位，无暗记、隐藏、空池、0～3 件时说法都一样，不推手序、不耗次数、不碰随机流；
## 两键互不影响，开着不补资格。A2 锁池到结清：确认单过期先刷新，原封重发回原结果，关键与两次读回不重抽不再收费，
## 按批次与实例号选一次，另一件留池，丢弃不回池且原始格数不减；旧手、换敌、跨遭遇、伪造候选都拒。
extends RefCounted

const K := preload("res://core/run/mod_28/mod28_theft_keys.gd")
const R := preload("res://core/run/mod_28/mod28_theft_rules.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const HD := preload("res://core/run/faith/p07_theft_pool_hand.gd")
const PR := preload("res://core/run/faith/p07_theft_pool_practice.gd")

const ENEMY := "s1:R1:m1:EX"
const BATCH := "s1:R1:m1:EX:loot"
const SEED := 20261728
## 合格物（两把同名短剑、伤药、绷带）与禁物（小包、制式券）
const OK_ROWS: Array = [["shortsword", 41], ["shortsword", 42], ["salve", 43]]
const BAN_ROWS: Array = [["bag_small", 44], ["ticket_standard", 45]]


static func _pool(n: int, sd: int = SEED) -> Dictionary:
	var entries: Array = []
	for i in n:
		entries.append(P.entry_of_def(PR.item_def(String(OK_ROWS[i][0])), int(OK_ROWS[i][1]), BATCH))
	for row in BAN_ROWS:
		entries.append(P.entry_of_def(PR.item_def(String(row[0])), int(row[1]), BATCH))
	return P.lock(ENEMY, BATCH, entries, sd)


static func _res(eye: Variant = null, mark: Variant = null, dev: Dictionary = {}) -> Dictionary:
	var cfg := {}
	if eye != null:
		cfg[K.EYE_KEY] = eye
	if mark != null:
		cfg[K.MARK_KEY] = mark
	return K.resolve(cfg, dev)


static func _ctx(left: int = 3, has_eye: bool = true) -> Dictionary:
	return {"left": left, "has_eye": has_eye, "case": 0, "insight": false}


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


static func run_keys(t: TestCase) -> void:
	var none := K.resolve({})
	t.eq([K.on(none, K.EYE_KEY), K.on(none, K.MARK_KEY)], [true, true], "not set: as before")
	var bad := _res("yes", null)
	t.eq([K.on(bad, K.EYE_KEY), K.why(bad, K.EYE_KEY), K.on(bad, K.MARK_KEY)], [false, K.WHY_BAD, true], "a bad value stops only that key")
	t.eq(K.why(_res(null, null, {K.MARK_KEY: false}), K.MARK_KEY), K.WHY_DEV_OFF, "dev override tightens")
	t.eq(K.on(_res(null, false, {K.MARK_KEY: true}), K.MARK_KEY), false, "dev override cannot open")
	t.eq(_res(null, null, {K.EYE_KEY: 3})["keys"][K.EYE_KEY]["notes"], [K.NOTE_DEV_BAD], "a bad dev value noted, ignored")
	t.eq(R.eye_now(_res(), false), false, "the key gives no Eye for Loot without the card")


static func run_mark_look(t: TestCase) -> void:
	var off := _res(null, false)
	var seen: Array = []
	var randi0 := 0
	seed(5)
	randi0 = randi()
	seed(5)
	for n in 4:
		var s := _pool(n)
		var before := R.facts(s)
		for marks in [0, 2]:
			for hidden in [false, true]:
				seen.append(R.mark_look(off, s, marks, hidden))
		t.eq(R.facts(s), before, "%d in the pool: a look writes nothing" % n)
	var same := true
	for v in seen:
		same = same and v == {"tier": "", "why": R.WHY_MARK_OFF}
	t.check(same, "off: one answer for 0-3 pieces, marks or none, hidden or not (no name, count or empty pool)")
	t.eq(randi(), randi0, "no global random draw")
	var on := _res()
	t.eq(R.mark_look(on, _pool(2), 0), P.mark_preview(_pool(2), 0), "on, no mark: the service's no_mark")
	t.eq(R.mark_look(on, _pool(0), 2)["why"], P.X_UNSEEN, "on, empty pool: the same 'cannot tell' as hidden")
	t.eq(R.mark_look(on, _pool(2), 2, true)["why"], P.X_UNSEEN, "on, hidden: cannot tell")
	var s3 := _pool(3)
	var look := R.mark_look(on, s3, 2)
	var first := String(P.draw(s3, 1, 1)[0])
	t.eq(look["tier"], String(P.entry(s3, first)["tier"]), "on: the first piece of the first hand's tier")
	# the mark key off does not stop the eye: still two to choose from
	var r := R.submit(_res(true, false), s3, R.ticket(_res(true, false), s3, "h1", 1, true), _ctx())
	t.eq((r["res"]["offer"] as Array).size(), 2, "mark off: Eye for Loot still offers two")
	t.eq(String(r["res"]["offer"][0]), first, "the first offered is the piece the mark would have told of")


static func run_eye(t: TestCase) -> void:
	var s := _pool(3)
	var off := _res(false, null)
	var r := R.submit(off, s, R.ticket(off, s, "h1", 1, true), _ctx())
	t.eq([r["ok"], (r["res"]["offer"] as Array).size(), bool(r["res"]["eye"])], [true, 1, false], "eye off: one piece, as without the card")
	t.eq(R.mark_look(off, s, 2)["why"], P.X_OK, "eye off: the mark still tells")
	var on := R.submit(_res(), s, R.ticket(_res(), s, "h1", 1, true), _ctx())
	t.eq([int(on["res"]["roll"]), int(on["res"]["pct"])], [int(r["res"]["roll"]), int(r["res"]["pct"])], "the same roll and rate either way")
	t.eq(String(on["res"]["offer"][0]), String(r["res"]["offer"][0]), "the first piece is the same either way")
	var one := _pool(1)
	t.eq((R.submit(_res(), one, R.ticket(_res(), one, "h1", 1, true), _ctx())["res"]["offer"] as Array).size(), 1, "one piece left: no choice of two")


## The first hand's first piece = the mark's; Eye picks B, A stays in the pool
static func run_pick_b(t: TestCase) -> void:
	var on := _res()
	var s := _pool(3)
	var tier := String(R.mark_look(on, s, 1)["tier"])
	var r := R.submit(on, s, R.ticket(on, s, "h1", 1, true), _ctx())
	s = r["state"]
	var offer: Array = r["res"]["offer"]
	var a := String(offer[0])
	var b := String(offer[1])
	t.eq(String(P.entry(s, a)["tier"]), tier, "the first offered matches the mark")
	var ctx := {"enemy": ENEMY, "enc": 1}
	t.eq(R.pick(s, {"enemy": "s1:R1:m1:E9", "enc": 1}, 1, BATCH, _uid(b))["why"], R.WHY_ENEMY, "another enemy: refused")
	t.eq(R.pick(s, {"enemy": ENEMY, "enc": 2}, 1, BATCH, _uid(b))["why"], R.WHY_STALE, "another encounter: refused")
	t.eq(R.pick(s, ctx, 1, "s1:R1:m1:E9:loot", _uid(b))["why"], R.WHY_FORGED, "another batch: forged")
	var outside := ""
	for k in s["pool"]:
		if not String(k) in offer:
			outside = String(k)
	if outside != "":
		t.eq(R.pick(s, ctx, 1, BATCH, _uid(outside))["why"], HD.X_NOT_OFFERED, "a piece not offered: refused")
	t.eq(R.pick(s, ctx, 1, BATCH, 45)["why"], HD.X_NOT_OFFERED, "a banned piece: refused")
	var got := R.pick(s, ctx, 1, BATCH, _uid(b))
	t.eq(got["ok"], true, "picked B by batch and number")
	s = got["state"]
	t.check(a in (s["pool"] as Array) and not b in (s["pool"] as Array), "A stays in the pool, B is gone")
	t.eq(R.pick(s, ctx, 1, BATCH, _uid(a))["why"], HD.X_PICKED, "no second pick")
	t.eq(R.pick(s, ctx, 1, BATCH, _uid(b))["res"].get("replay", false), true, "the same pick again: the first result")
	var cells := P.taken_cells(s, 1)
	s = P.drop(s, b)["state"]
	t.check(not b in (s["pool"] as Array), "dropped: not back in the pool")
	t.eq(P.taken_cells(s, 1), cells, "dropping keeps the raw cells taken (for MOD-26)")
	t.eq(R.pick(s, ctx, 0, BATCH, _uid(a))["why"], HD.X_NO_HAND, "an old or missing hand: refused")


static func run_stale(t: TestCase) -> void:
	var s := _pool(3)
	var tk := R.ticket(_res(), s, "h1", 1, true)
	var before := R.facts(s)
	var r := R.submit(_res(false, null), s, tk, _ctx())
	t.eq([r["ok"], r["why"], r["res"]["pay"]], [false, R.WHY_STALE, 0], "eye turned off after the preview: refresh first, no charge")
	t.eq(R.facts(r["state"]), before, "nothing written")
	t.eq(R.submit(_res(), s, tk, _ctx(3, false))["why"], R.WHY_STALE, "the card gone: stale")
	var done := R.submit(_res(), s, tk, _ctx())
	t.eq([done["ok"], done["res"]["pay"]], [true, 1, ], "the fresh one: charged once")
	var s1: Dictionary = done["state"]
	var off := _res(false, false)
	var again := R.submit(off, s1, tk, _ctx())
	t.eq([again["ok"], again["res"]["replay"], again["res"]["offer"], again["res"].get("pay", 0)], [true, true, done["res"]["offer"], 0],
		"sent again with both keys off: the first result, no new charge")
	t.eq(R.facts(again["state"]), R.facts(s1), "nothing written")
	var back := P.read_back(P.read_back(s1))
	t.eq(R.facts(back), R.facts(s1), "two read-backs: the same")
	t.eq(R.submit(off, back, tk, _ctx())["res"]["offer"], done["res"]["offer"], "read back, off: the same offer, no redraw")
	var moved := tk.duplicate()
	moved["enc"] = 2
	t.eq(R.submit(_res(), s1, moved, _ctx())["why"], HD.X_STALE, "the same request from another encounter: stale (the service)")
	t.eq(R.submit(_res(), s1, R.ticket(_res(), s, "h2", 1, true), _ctx())["why"], R.WHY_STALE, "a ticket from before the hand: stale")
	var b := String(done["res"]["offer"][1])
	t.eq(R.pick(back, {"enemy": ENEMY, "enc": 1}, 1, BATCH, _uid(b))["ok"], true, "read back, off: picked once by number")


static func run_empty_left_miss(t: TestCase) -> void:
	var e := _pool(0)
	var r := R.submit(_res(), e, R.ticket(_res(), e, "h1", 1, true), _ctx())
	t.eq([r["why"], r["res"]["pay"]], [HD.X_EMPTY, 0], "empty pool: nothing paid")
	t.check(P.known_empty(r["state"]), "the confirmed empty is the service's own record")
	var z := _pool(2)
	t.eq(R.submit(_res(), z, R.ticket(_res(), z, "h1", 1, true), _ctx(0))["why"], HD.X_LEFT, "no chances left: refused")
	# a seed whose second hand misses
	var sd := SEED
	while HD.lands(HD.pct(2, 0, false), HD.roll_of(_pool(3, sd), 2)):
		sd += 1
	var s := _pool(3, sd)
	var first := R.submit(_res(), s, R.ticket(_res(), s, "h1", 1, true), _ctx())
	s = first["state"]
	s = R.pick(s, {"enemy": ENEMY, "enc": 1}, 1, BATCH, _uid(String(first["res"]["offer"][0])))["state"]
	var miss := R.submit(_res(), s, R.ticket(_res(), s, "h2", 1, true), _ctx())
	t.eq([miss["ok"], miss["res"]["hit"], miss["res"]["offer"]], [true, false, []], "a miss: no piece")
	t.eq(R.pick(miss["state"], {"enemy": ENEMY, "enc": 1}, 2, BATCH, 41)["why"], HD.X_MISSED, "nothing to pick after a miss")


## The four combinations and missing / bad keys on one seed: rolls, rates and the first piece never move
static func run_four(t: TestCase) -> void:
	var rows := {}
	for e in [true, false, null, "x"]:
		for m in [true, false]:
			var res := _res(e, m)
			var s := _pool(3)
			var look := R.mark_look(res, s, 1)
			var r := R.submit(res, s, R.ticket(res, s, "h1", 1, true), _ctx())
			rows["%s/%s" % [e, m]] = [String(look["tier"]), (r["res"]["offer"] as Array).size(), int(r["res"]["roll"]), String(r["res"]["offer"][0])]
	t.eq([rows["true/true"][1], rows["false/true"][1], rows["<null>/true"][1], rows["x/true"][1]], [2, 1, 2, 1], "eye: on, off, missing (on), bad (off)")
	t.eq([rows["true/false"][0], rows["true/true"][0] != ""], ["", true], "mark: off gives no tier, on does")
	var same := true
	for k in rows:
		same = same and rows[k][2] == rows["true/true"][2] and rows[k][3] == rows["true/true"][3]
	t.check(same, "the same roll and first piece in every combination")
