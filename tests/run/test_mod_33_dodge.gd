## MOD-33 躲藏与轻步：两键 [Mod33DodgeKeys]，[Mod33DodgeRules] 用 L2-17 闪避的 hide_pct / fresh / chance / foe 复算。
## A1：T24 全带 44、换轻 45、卸件 46；换轻一组仅关躲藏 25、仅关轻步 25、全关 5，常驻与层数分列；关效果不删牌、不丢固有一层或委托货。
## A2：确认核 A 与同名 B 的实例、实重、空格，换货后旧单失效；移除 A 的 46 不达标；45 用 44、45 重放下一击 30、45；
## 两组 25 闪过后的层数与下一击；上限、无躲藏、重复事件、下一场重新启用。
extends RefCounted

const K := preload("res://core/run/mod_33/mod33_dodge_keys.gd")
const R := preload("res://core/run/mod_33/mod33_dodge_rules.gd")
const T := preload("res://core/run/faith/p07_trial_loadhide.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")


static func _res(hide: Variant = null, light: Variant = null, dev: Dictionary = {}) -> Dictionary:
	var cfg := {}
	if hide != null:
		cfg[K.HIDE_KEY] = hide
	if light != null:
		cfg[K.LIGHT_KEY] = light
	return K.resolve(cfg, dev)


static func _swapped() -> Dictionary:
	return T.swap_light(T.fresh())["state"]


static func _unloaded() -> Dictionary:
	return T.toggle(T.fresh(), T.U_LAST)["state"]


static func _locked(res: Dictionary, s: Dictionary) -> Dictionary:
	return R.confirm(res, s, R.ticket(res, s))["state"]


static func run_keys(t: TestCase) -> void:
	var none := K.resolve({})
	t.eq([K.on(none, K.HIDE_KEY), K.on(none, K.LIGHT_KEY)], [true, true], "not set: as before")
	var bad := _res(1, null)
	t.eq([K.on(bad, K.HIDE_KEY), K.why(bad, K.HIDE_KEY), K.on(bad, K.LIGHT_KEY)], [false, K.WHY_BAD, true], "a bad value stops only that key")
	t.eq(K.why(_res(null, null, {K.LIGHT_KEY: false}), K.LIGHT_KEY), K.WHY_DEV_OFF, "dev override closes")
	t.eq(K.on(_res(false, null, {K.HIDE_KEY: true}), K.HIDE_KEY), false, "dev override cannot open")


static func run_three_groups(t: TestCase) -> void:
	var on := _res()
	var got: Array = []
	for s in [T.fresh(), _swapped(), _unloaded()]:
		got.append(int(R.start(on, R.trial_input(s))["pct"]))
	t.eq(got, [44, 45, 46], "T24: all carried 44, light swap 45, unloaded 46")
	t.eq(got, [int(T.preview(T.fresh())["pct"]), int(T.preview(_swapped())["pct"]), int(T.preview(_unloaded())["pct"])], "the same as T24's own preview")
	var rows := {}
	for k in [["hide_off", _res(false, true)], ["light_off", _res(true, false)], ["both_off", _res(false, false)]]:
		var st := R.start(k[1], R.trial_input(_swapped()))
		rows[k[0]] = [int(st["pct"]), int(st["hide"]), int(st["base_layers"]), int(st["extra_layers"])]
	t.eq(rows["hide_off"], [25, 0, 1, 4], "light swap, hide off: 25 = 0 standing + 5 layers (1 own + 4 light)")
	t.eq(rows["light_off"], [25, 20, 1, 0], "light swap, light step off: 25 = 20 standing + 1 own layer")
	t.eq(rows["both_off"], [5, 0, 1, 0], "both off: 5, the own layer kept")
	var st := R.start(_res(false, false), R.trial_input(_swapped()))
	t.eq([st["cards"], int(st["hide_raw"])], [{"hide": true, "light": T.LIGHT}, 20], "the cards stay held; hide still measurable")
	t.check(T.held(_swapped(), T.U_A), "the goods stay")
	var none := R.start(_res(), {"hide_card": false, "free": T.free_cells(_swapped()), "weight": T.weight(_swapped()), "capacity": 48, "light": 4})
	t.eq([int(none["hide"]), int(none["pct"])], [0, 25], "no Hide card: standing 0, the key gives none")


static func run_confirm(t: TestCase) -> void:
	var on := _res()
	var s := _swapped()
	var tk := R.ticket(on, s)
	t.eq([(tk["rows"] as Array).size(), tk["weight"], (tk["free"] as Array).size()], [4, 24, 5], "the ticket: four pieces by instance, weight 24, 5 free cells")
	# A and B change places (same name, same weight): the instances moved, the old ticket goes
	var moved: Dictionary = T.switch(s, T.S_SWAPPED)["state"]
	moved = T.swap_light(moved)["state"]
	t.eq(T.weight(moved), T.weight(s), "same weight after A and B swap places")
	t.eq(R.confirm(on, moved, tk)["why"], R.WHY_STALE, "A and B swapped: the old ticket is stale")
	var light_back: Dictionary = T.swap_light(s)["state"]
	t.eq(R.confirm(on, light_back, tk)["why"], R.WHY_STALE, "the light piece swapped back: stale")
	t.eq(R.confirm(_res(false, null), s, tk)["why"], R.WHY_STALE, "a key changed: stale")
	var c := R.confirm(on, s, tk)
	t.eq([c["ok"], int(c["res"]["pct"])], [true, 45], "confirmed at 45")
	t.eq(R.met(c["state"])["met"], true, "goal met")
	t.eq(R.confirm(on, c["state"], tk)["why"], R.WHY_LOCKED, "no second confirm")
	t.eq(T.toggle(c["state"], T.U_A)["why"], T.X_LOCKED, "the load is locked (the T24 rule)")
	var no_a: Dictionary = T.toggle(_unloaded(), T.U_A)["state"]
	var na := _locked(on, T.toggle(T.fresh(), T.U_A)["state"])
	t.eq([int(na["locked"]["pct"]), R.met(na)["met"], R.met(na)["goods"]], [46, false, false], "A removed: 46 but not met")
	t.check(not T.held(no_a, T.U_A), "sanity: A off")


static func run_replay(t: TestCase) -> void:
	var on := _res()
	var a := _locked(on, _swapped())
	var hit := R.hit(a, "h1", 44)
	t.eq([hit["res"]["dodged"], hit["res"]["layers_before"], hit["res"]["layers_after"], hit["res"]["next"]], [true, 5, 2, 30], "45, roll 44: dodged, 5 → 2 layers, next 30")
	var b := R.hit(a, "h1", 45)
	t.eq([b["res"]["dodged"], b["res"]["layers_after"], b["res"]["next"]], [false, 5, 45], "45, roll 45: hit, layers kept, next 45")
	var again := R.hit(hit["state"], "h1", 99)
	t.eq([again["res"]["dodged"], again["res"]["next"], (again["state"]["fight"] as Dictionary)["layers"]], [true, 30, 2], "the same event again: the first result, no second halving")
	var ho := R.hit(_locked(_res(false, true), _swapped()), "h1", 0)
	t.eq([ho["res"]["layers_after"], ho["res"]["next"]], [2, 10], "hide off 25: dodged, 2 layers left, next 10")
	var lo := R.hit(_locked(_res(true, false), _swapped()), "h1", 0)
	t.eq([lo["res"]["layers_after"], lo["res"]["next"]], [0, 20], "light off 25: dodged, 0 layers left, next 20 (standing only)")
	# the cap
	var big := R.start(on, {"hide_card": true, "free": range(12), "weight": 0, "capacity": 48, "light": 7})
	t.eq([int(big["layers"]), int(big["pct"])], [8, D.PCT_CAP], "the cap: 8 layers, 70%")
	# a key turned off after the confirm does not reach this fight; the next fight reads it again
	var locked := _locked(on, _swapped())
	var cont := R.hit(locked, "h2", 99)
	t.eq(int(cont["res"]["pct"]), 45, "keys changed after confirming: this fight keeps its snapshot")
	var next := _locked(_res(false, false), T.back_out(locked)["state"])
	t.eq(int(next["locked"]["pct"]), 5, "next fight with both off: 5")
	var again_on := _locked(on, T.back_out(next)["state"])
	t.eq(int(again_on["locked"]["pct"]), 45, "next fight with both on again: 45")
	t.eq(R.hit(_swapped(), "x", 0)["why"], T.X_NOT_LOCKED, "no hits before the confirm")
