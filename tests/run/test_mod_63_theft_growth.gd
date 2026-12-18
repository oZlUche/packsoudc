## MOD-63 真实偷取后的升级资格与休息补次（[Mod63Growth] [Mod63Run]）：偷取全走 MOD-57（真实池、一次付款），升级与休息
## 直接在同一份 s50.ledger 上交 Mod31Ledger.open_up / pick / rest，不另发账本请求。E1 3/3 首手取 13 留 12、实付后 2/3、
## 之后的普通升级出留一手 → 3/4、合法休息 → 4/4；空池按实际费用（不付不得资格）、取消、写失败与重发；第二手 89 在 90% / 70%
## 分路，失手按实付记、强制迎战不重扣；选物、整理、战斗中锁升级与休息；card.keep × rest.refill 四组合、两轮读档、同号恢复。
## 本支不含 MOD-30、账本、MOD-31、MOD-28：只核拒。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_casework.gd")

const PICKS := ["case_mark", "case_mark"]
const CASE := "steal.case_bonus"


static func _skip(t: TestCase) -> bool:
	if Mod63Keys.present():
		return false
	var s := {"s50": {"ledger": {}}, "rec": {}}
	t.eq([Mod63Growth.offer(s, Mod57Config.from({}), "u1")["why"], Mod63Growth.rest(s, Mod57Config.from({}), "r1")["ok"]],
		[Mod63Growth.X_ABSENT, false], "配套不在：升级与休息拒，不写")
	return true


static func _open(cfg: Mod57Config, sd: int = -1, entries: Variant = null) -> Dictionary:
	return Mod57Menu.open("slot1", "trip1", cfg, PICKS, true, true, 1, sd, entries)["state"]


static func _uid(k: String) -> int:
	return int(k.get_slice("#", 1))


static func _sorted(a: Array) -> Array:
	var b := a.duplicate()
	b.sort()
	return b


static func _go(s: Dictionary, cfg: Mod57Config, act: String, req: String, write_ok := true) -> Dictionary:
	return Mod63Growth.go(s, cfg, Mod63Growth.look(s, cfg, act, req), req, {}, write_ok)


## 首手：偷、取 13、整理完；返回 [状态, 偷的回执, 候选]
static func _first(s: Dictionary, cfg: Mod57Config) -> Array:
	var r := _go(s, cfg, "steal", "h1")
	var offer: Array = r["res"]["offer"]
	var p := Mod63Growth.take(r["state"], 1, 13)
	return [Mod63Growth.tidied(p["state"])["state"], r["res"], offer]


static func run_main(t: TestCase) -> void:
	t.begin("MOD-63 · A2 E1 3/3 掷 21 取 13 留 12 → 2/3 → 留一手 3/4 → 休息 4/4；选物 / 整理中锁")
	if _skip(t):
		return
	var cfg := Mod57Config.from({})
	var s := _open(cfg, T.seed_for_roll(89))
	var o0 := Mod63Growth.offer(s, cfg, "uA")
	t.eq([o0["ok"], (o0["res"]["offer"] as Array).has("keep"), o0["res"]["left"], o0["res"]["cap"]], [true, false, 3, 3], "没实付：普通升级不出留一手")
	s = Mod63Growth.skip(o0["state"], cfg, "uA")["state"]
	var r := _go(s, cfg, "steal", "h1")
	var offer: Array = r["res"]["offer"]
	t.eq([r["res"]["roll"], r["res"]["pay"], r["res"]["left"], _sorted(offer.map(func(key: String) -> int: return _uid(key)))], [21, 1, 2, [12, 13]], "首手掷 21，付 1，余 2，候选 12 / 13")
	var lk := Mod63Growth.offer(r["state"], cfg, "uB")
	t.eq([lk["why"], lk["res"]["stage"], lk["state"] == r["state"], Mod63Growth.rest(r["state"], cfg, "r1")["why"]], [Mod63Growth.X_BUSY, "pick", true, Mod63Growth.X_BUSY], "选物中：升级与休息拒")
	var p := Mod63Growth.take(r["state"], 1, 13)
	t.eq([Mod63Growth.offer(p["state"], cfg, "uB")["why"], Mod63Growth.offer(p["state"], cfg, "uB")["res"]["stage"]], [Mod63Growth.X_BUSY, "tidy"], "整理中：拒")
	s = Mod63Growth.tidied(p["state"])["state"]
	var f := Mod63Growth.facts(s)
	t.eq([f["bag"], f["left"], f["cap"], f["acts"].get("steal", 0), f["first_spend_up"]], [[["E1", 1, 13]], 2, 3, 1, 3], "取 13 留 12、2/3、账本只有一次偷取请求、首次实付在第 4 次升级之前")
	var o := Mod63Growth.offer(s, cfg, "uB")
	t.check((o["res"]["offer"] as Array).has("keep"), "回到页面后开的普通升级：出留一手")
	var k := Mod63Growth.pick(o["state"], cfg, "uB", "keep", "pB")
	t.eq([k["ok"], k["res"]["left"], k["res"]["cap"]], [true, 3, 4], "选留一手：3/4")
	var rs := Mod63Growth.rest(k["state"], cfg, "r1")
	t.eq([rs["ok"], rs["res"]["gained"], rs["res"]["left"], rs["res"]["cap"]], [true, 1, 4, 4], "合法休息：4/4")
	var again := Mod63Growth.rest(rs["state"], cfg, "r1")
	t.eq([again["why"], again["state"] == rs["state"]], ["rest_seen", true], "同一休息号：不再给")
	t.eq(Mod63Growth.facts(rs["state"])["acts"].get("steal", 0), 1, "升级与休息没有另发账本请求")


static func run_second(t: TestCase) -> void:
	t.begin("MOD-63 · 第二手 89：90% 中 / 70% 失手强制应战，按实付记，迎战不重扣；战中锁")
	if _skip(t):
		return
	var rows: Array = []
	for off in [[], [CASE]]:
		var cfg := Mod57Config.from({CASE: false} if not off.is_empty() else {})
		var s: Dictionary = _first(_open(cfg, T.seed_for_roll(89)), cfg)[0]
		var r := _go(s, cfg, "steal", "h2")
		var row := [off, r["res"]["pct"], r["res"]["roll"], r["res"]["hit"], r["res"]["pay"], r["res"]["left"], Mod63Growth.busy(r["state"])]
		if not bool(r["res"]["hit"]):
			var fb := Mod63Growth.offer(r["state"], cfg, "uB")
			var fg := _go(r["state"], cfg, "fight", "f1")
			var inb := Mod63Growth.offer(fg["state"], cfg, "uB")
			var won := Mod63Growth.battle_over(fg["state"], true)
			var after := Mod63Growth.offer(won["state"], cfg, "uB")
			row.append_array([fb["why"], fg["res"]["cost"], fg["res"]["left"], inb["why"], after["ok"], (after["res"]["offer"] as Array).has("keep")])
		rows.append(row)
	t.eq(rows, [[[], 90, 89, true, 1, 1, "pick"],
		[[CASE], 70, 89, false, 1, 1, "forced", Mod63Growth.X_BUSY, 0, 1, Mod63Growth.X_BUSY, true, true]],
		"开 90 中、关 70 失手：都付 1 余 1；强制应战时锁，迎战付 0 余 1，战中锁，打完可领且有留一手")


static func run_empty(t: TestCase) -> void:
	t.begin("MOD-63 · 空池按实际费用：不付不得资格")
	if _skip(t):
		return
	var cfg := Mod57Config.from({})
	var s := _open(cfg, -1, [])
	var r := _go(s, cfg, "steal", "h1")
	var o := Mod63Growth.offer(r["state"], cfg, "uB")
	t.eq([r["why"], r["res"]["pay"], o["ok"], (o["res"]["offer"] as Array).has("keep"), o["res"]["left"], Mod63Growth.facts(o["state"])["first_spend_up"]],
		["empty", 0, true, false, 3, -1], "探明空：不付，升级照开但没有留一手")


static func run_cancel_write(t: TestCase) -> void:
	t.begin("MOD-63 · 取消、写失败与重发")
	if _skip(t):
		return
	var cfg := Mod57Config.from({})
	var s: Dictionary = _first(_open(cfg, T.seed_for_roll(89)), cfg)[0]
	var c := Mod63Growth.rest(s, cfg, "r1", true)
	t.eq([c["ok"], c["why"], c["state"] == s], [false, "cancelled", true], "取消休息：不给、不记")
	var wo := Mod63Growth.offer(s, cfg, "uB", {}, false)
	t.eq([wo["why"], wo["state"] == s], [Mod63Growth.X_WRITE, true], "开升级写失败：零改动")
	var o := Mod63Growth.offer(s, cfg, "uB")
	var wp := Mod63Growth.pick(o["state"], cfg, "uB", "keep", "pB", false)
	t.eq([wp["why"], wp["state"] == o["state"]], [Mod63Growth.X_WRITE, true], "选牌写失败：零改动")
	var k := Mod63Growth.pick(o["state"], cfg, "uB", "keep", "pB")
	var k2 := Mod63Growth.pick(k["state"], cfg, "uB", "keep", "pB")
	t.eq([k["res"]["cap"], k2["ok"], k2["res"]["cap"], k2["state"]["s50"]["ledger"]["keep"]], [4, true, 4, 1], "同号重发：原结果，上限不再加")
	var wr := Mod63Growth.rest(k["state"], cfg, "r1", false, false)
	t.eq([wr["why"], wr["state"] == k["state"]], [Mod63Growth.X_WRITE, true], "休息写失败：零改动")
	var rr := Mod63Growth.rest(k["state"], cfg, "r1")
	t.eq([rr["res"]["gained"], rr["res"]["left"]], [1, 4], "同号重发休息：给一次")
	var sk := Mod63Growth.skip(Mod63Growth.offer(rr["state"], cfg, "uC")["state"], cfg, "uC")
	t.eq([sk["ok"], sk["res"]["left"], sk["res"]["cap"]], [true, 4, 4], "跳过升级：什么都不拿")


static func run_switches(t: TestCase) -> void:
	t.begin("MOD-63 · card.keep × rest.refill 四组合，两轮读档与同号恢复保留已得上限")
	if _skip(t):
		return
	var rows: Array = []
	for keep_on in [true, false]:
		for rest_on in [true, false]:
			var raw := {}
			if not keep_on:
				raw[Mod63Keys.KEEP] = false
			if not rest_on:
				raw[Mod63Keys.REST] = false
			var cfg := Mod57Config.from(raw)
			var s: Dictionary = _first(_open(cfg, T.seed_for_roll(89)), cfg)[0]
			var o := Mod63Growth.offer(s, cfg, "uB")
			var k := Mod63Growth.pick(o["state"], cfg, "uB", "keep", "pB")
			var s2: Dictionary = k["state"] if bool(k["ok"]) else o["state"]
			var back: Array = Mod63Run.round_trip(s2, cfg)
			back = Mod63Run.round_trip(back[0], back[1])
			var rp := Mod63Growth.pick(back[0], back[1], "uB", "keep", "pB")
			var rs := Mod63Growth.rest(back[0], back[1], "r1")
			rows.append([keep_on, rest_on, (o["res"]["offer"] as Array).has("keep"), k["why"], int(s2["s50"]["ledger"]["cap"]),
				int(back[0]["s50"]["ledger"]["cap"]), rp["ok"] == k["ok"], rs["res"].get("gained", -1), rs["res"]["left"], rs["res"]["cap"], rs["res"]["why_off"]])
	t.eq(rows, [[true, true, true, "", 4, 4, true, 1, 4, 4, ""], [true, false, true, "", 4, 4, true, 0, 3, 4, "disabled"],
		[false, true, false, "disabled", 3, 3, true, 1, 3, 3, ""], [false, false, false, "disabled", 3, 3, true, 0, 2, 3, "disabled"]],
		"关留一手：不供选、选拒；关补次：休息照常但不给；两轮读档后上限照旧，同号选牌结果不变")
	var cfg_on := Mod57Config.from({})
	var s3: Dictionary = _first(_open(cfg_on, T.seed_for_roll(89)), cfg_on)[0]
	s3 = Mod63Growth.pick(Mod63Growth.offer(s3, cfg_on, "uB")["state"], cfg_on, "uB", "keep", "pB")["state"]
	var cfg_off := Mod57Config.from({Mod63Keys.KEEP: false, Mod63Keys.REST: false})
	var o2 := Mod63Growth.offer(s3, cfg_off, "uC")
	t.eq([(o2["res"]["offer"] as Array).has("keep"), o2["res"]["cap"]], [false, 4], "之后关留一手：已得上限 4 不撤，新供选没有")
