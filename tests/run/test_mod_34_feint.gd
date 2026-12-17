## MOD-34 假退必闪与借势：两键 [Mod34FeintKeys]，[Mod34FeintRules] 用 L2-17 闪避的 fresh / foe 复算 T22 四事件。
## A1：关假退只少一个选项，旧的假退选择被拒、不改成普通开战；关借势不取消必闪、普通闪避也不回耐；不补牌；方案战前固定。
## A2：起始 4/10、一层：全开只闪 B、D，实回 6、受 6；关借势受 6、实回 0；普通取样 99 受 21；拆成三击、重发、6/10、满耐、
## 追加 5% 来袭取样 4 / 5 的抽样与层数；交事件号、判定来源、取样次数、实损与实回。
extends RefCounted

const K := preload("res://core/run/mod_34/mod34_feint_keys.gd")
const R := preload("res://core/run/mod_34/mod34_feint_rules.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const HELD := {"feint": true, "lean": 1}


static func _res(feint: Variant = null, lean: Variant = null, dev: Dictionary = {}) -> Dictionary:
	var cfg := {}
	if feint != null:
		cfg[K.FEINT_KEY] = feint
	if lean != null:
		cfg[K.LEAN_KEY] = lean
	return K.resolve(cfg, dev)


static func _plan(res: Dictionary, choice: String, which: String = "base", held: Dictionary = HELD) -> Dictionary:
	return R.fix(res, held, R.ticket(res, held, choice), P07TrialDodge.start_of(which))["plan"]


static func _run(res: Dictionary, choice: String, which: String = "base") -> Dictionary:
	return R.run(_plan(res, choice, which), P07TrialDodge.events_of(which))


static func _srcs(out: Dictionary) -> Array:
	var a: Array = []
	for r in out["rows"]:
		a.append([String((r as Dictionary)["id"]).trim_prefix("T22-"), String(r["src"])])
	return a


static func run_keys(t: TestCase) -> void:
	var none := K.resolve({})
	t.eq([K.on(none, K.FEINT_KEY), K.on(none, K.LEAN_KEY)], [true, true], "not set: as before")
	t.eq(K.FEINT_KEY, "action.feint", "the feint key name as MOD-30")
	var bad := _res("x", null)
	t.eq([K.on(bad, K.FEINT_KEY), K.why(bad, K.FEINT_KEY), K.on(bad, K.LEAN_KEY)], [false, K.WHY_BAD, true], "a bad value stops only that key")
	t.eq(K.on(_res(null, false, {K.LEAN_KEY: true}), K.LEAN_KEY), false, "dev override cannot open")


static func run_choices(t: TestCase) -> void:
	t.eq(R.options(_res(), HELD), [R.PLAIN, R.FEINT], "both on: plain or feint")
	t.eq(R.options(_res(false, null), HELD), [R.PLAIN], "feint off: only the plain fight")
	t.eq(R.options(_res(), {"feint": false, "lean": 1}), [R.PLAIN], "no 01S4: the key gives none")
	var old := R.ticket(_res(), HELD, R.FEINT)
	var off := R.fix(_res(false, null), HELD, old, P07TrialDodge.start_of("base"))
	t.eq([off["ok"], off["why"], off["plan"]], [false, R.WHY_FEINT_OFF, {}], "an old feint choice after turning off: refused, not turned into a plain fight")
	var plain := R.fix(_res(false, null), HELD, R.ticket(_res(false, null), HELD, R.PLAIN), P07TrialDodge.start_of("base"))
	t.eq([plain["ok"], plain["plan"]["feint"]], [true, false], "the plain fight still goes")
	t.eq(R.fix(_res(), {"feint": false, "lean": 1}, R.ticket(_res(), {"feint": false, "lean": 1}, R.FEINT), {})["why"], R.WHY_NO_CARD, "feint without the card: refused")
	t.eq(R.fix(_res(null, false), HELD, old, {})["why"], R.WHY_STALE, "lean turned off after the ticket: stale, choose again")
	t.eq(R.fix(_res(), HELD, {"choice": "run"}, {})["why"], R.WHY_CHOICE, "an unknown choice")
	t.eq(int(_plan(_res(null, false), R.FEINT)["lean"]), 0, "lean off: 0 copies in the fixed plan")
	t.eq(int(_plan(_res(), R.FEINT)["lean"]), 1, "lean on: the held copy")


static func run_t22(t: TestCase) -> void:
	var full := _run(_res(), R.FEINT)
	t.eq(_srcs(full), [["A", D.SRC_SKIP], ["B", D.SRC_SURE], ["C", D.SRC_SKIP], ["D", D.SRC_SURE]], "both on: B and D by the sure dodge")
	t.eq([full["loss"], full["regain"], full["layers"], full["draws"], full["stamina"]], [6, 6, 1, 0, 10], "loss 6, regain 6, 1 layer, no draw, 10/10")
	var nolean := _run(_res(null, false), R.FEINT)
	t.eq(_srcs(nolean), _srcs(full), "lean off: the same sure dodges")
	t.eq([nolean["loss"], nolean["regain"], nolean["layers"]], [6, 0, 1], "lean off: still 6 loss, regain 0")
	var plain := _run(_res(), R.PLAIN)
	t.eq([plain["loss"], plain["regain"], plain["draws"]], [21, 0, 2], "plain, roll 99: 21 loss, two draws")
	var plain_off := _run(_res(false, null), R.PLAIN)
	t.eq(plain_off["loss"], 21, "feint off: the plain fight is the same")
	var split := _run(_res(), R.FEINT, "split_b")
	t.eq(_srcs(split).slice(1, 4), [["B1", D.SRC_SURE], ["B2", D.SRC_SURE], ["B3", D.SRC_ROLL_MISS]], "three separate hits: the sure dodge covers two")
	t.eq([split["loss"], split["regain"], split["draws"]], [15, 6, 2], "split: 15 loss, regain 6, two draws")
	var low := _run(_res(), R.FEINT, "low_stamina")
	t.eq([low["regain"], low["stamina"]], [4, 10], "start 6/10: regain 4 to the cap")
	var top := R.run(R.fix(_res(), HELD, R.ticket(_res(), HELD, R.FEINT), {"lean": 1, "stamina": 10, "stamina_max": 10})["plan"], P07TrialDodge.events_of("base"))
	t.eq([top["regain"], top["loss"]], [0, 6], "full stamina: regain 0")
	var e4 := _run(_res(), R.FEINT, "third_4")
	var r4: Dictionary = e4["rows"][4]
	t.eq([r4["src"], r4["pct"], r4["roll"], r4["layers_before"], r4["layers_after"], r4["draws"]], [D.SRC_CHANCE, 5, 4, 1, 0, 1], "a third attack at 5%, roll 4: dodged, 1 → 0 layers, one draw")
	var e5 := _run(_res(), R.FEINT, "third_5")
	var r5: Dictionary = e5["rows"][4]
	t.eq([r5["src"], r5["roll"], r5["layers_after"], r5["loss"], e5["loss"]], [D.SRC_ROLL_MISS, 5, 1, 5, 11], "roll 5: hit for 5, layers kept")
	var e4off := _run(_res(null, false), R.FEINT, "third_4")
	t.eq([e4off["rows"][4]["src"], e4off["rows"][4]["stamina"]], [D.SRC_CHANCE, 0], "lean off: an ordinary dodge gives no stamina either")


static func run_resend(t: TestCase) -> void:
	var out := _run(_res(), R.FEINT)
	var ev: Dictionary = P07TrialDodge.events_of("base")[3]
	var again := R.send(out["state"], ev)
	t.eq([again["res"]["replay"], again["res"]["src"], again["res"]["draws"], again["res"]["stamina"]], [true, D.SRC_SURE, 0, 3], "the same event again: the first receipt")
	t.eq([(again["state"] as Dictionary)["stamina"], (again["state"] as Dictionary)["sure"]], [10, 0], "nothing given or taken twice")
