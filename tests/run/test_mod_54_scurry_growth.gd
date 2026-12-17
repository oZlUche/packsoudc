## MOD-54 游走升级到实付攻击补层（[Mod54Config] [Mod54Growth] [Mod54Run]），共享账本升级牌 + MOD-38 计数补层。
## 本支不含账本与 MOD-31：只核不在时只拒不写；配套副本（#1859 53e42e932 的账本与 core/run/mod_31/）在时跑全部：
## 零至三份逐次升级、封顶后不再供选、过期选项、同号重发、取消改选与升级余量；关供选不撤已持、关补层只停计数；
## T25 三份 0 / 5 / 10 补到 4 层、39 / 40 冷却分界、立即与等 0.1 秒在 51 的实损、触发号与取样；有效开关变了才 retune；
## 两轮读档、下一场开关与重送不多记攻击。
extends RefCounted

const TR := preload("res://core/run/faith/p07_trial_restack.gd")
const D := preload("res://core/run/faith/p07_andreus_combos_dodge.gd")

const CARD := "card.scurry"
const RAT := "dodge.rat"


static func _open(cfg: Mod54Config) -> Dictionary:
	return Mod54Growth.open("slot1", "trip1", cfg)["state"]


static func _held(n: int) -> Dictionary:
	var on := Mod54Config.from({})
	var s := _open(on)
	for i in n:
		s = Mod54Growth.offer(s, on, "up%d" % i)["state"]
		s = Mod54Growth.pick(s, on, "up%d" % i, "scurry", "pk%d" % i)["state"]
	return s


static func _events(route: String) -> Array:
	var ev := TR.first_wave()
	ev.append_array(TR.wave(route))
	ev.append(TR._foe("f51", TR.LAST_T, 20))
	return ev


## 开一场并送完 [param evs]
static func _fight(s: Dictionary, cfg: Mod54Config, id: String, evs: Array) -> Dictionary:
	var st: Dictionary = Mod54Growth.start(s, cfg, id)["state"]
	for ev in evs:
		st = Mod54Growth.send(st, id, ev)["state"]
	return st


static func _row(s: Dictionary, id: String, name: String) -> Dictionary:
	for r in s["fights"][id]["rows"]:
		if String((r as Dictionary)["id"]) == "T25-" + name and not bool((r as Dictionary).get("replay", false)):
			return r
	return {}


static func _absent(t: TestCase) -> bool:
	if Mod54Keys.present():
		return false
	t.eq(Mod54Growth.start({"ledger": {}, "fights": {}}, Mod54Config.from({}), "f1")["why"], Mod54Keys.WHY_ABSENT,
		"配套不在：开战拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-54 · 账本与 MOD-31 不在：只拒不写，不伪造升级")
	if Mod54Keys.present():
		t.check(Mod54Config.from({}).c31 != null, "配套副本在：读到 MOD-31 配置")
		return
	var cfg := Mod54Config.from({})
	var o := Mod54Growth.open("slot1", "trip1", cfg)
	var s: Dictionary = o["state"]
	t.eq([o["ok"], o["why"], Mod54Growth.copies(s)], [false, Mod54Keys.WHY_ABSENT, 0], "开局拒，份数 0")
	for got in [Mod54Growth.offer(s, cfg, "up0"), Mod54Growth.pick(s, cfg, "up0", "scurry", "p"), Mod54Growth.skip(s, cfg, "up0"),
			Mod54Growth.start(s, cfg, "f1")]:
		t.eq([got["why"], got["state"] == s], [Mod54Keys.WHY_ABSENT, true], "其余操作拒")
	t.eq([cfg.rat_on(), Mod54Growth.send(s, "f1", {})["why"]], [true, Mod54Growth.X_NO_FIGHT], "补层键照 MOD-38；没开战不收事件")


static func run_upgrade(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-54 · 零至三份逐次升级、封顶不再供选；过期选项、同号重发、取消改选核升级余量")
	var on := Mod54Config.from({})
	var s := _open(on)
	var rows: Array = []
	for i in 3:
		var o := Mod54Growth.offer(s, on, "up%d" % i)
		var p := Mod54Growth.pick(o["state"], on, "up%d" % i, "scurry", "pk%d" % i)
		s = p["state"]
		rows.append([(o["res"]["offer"] as Array).has("scurry"), o["res"]["scurry_preview"]["left"], p["res"]["scurry_now"]])
	t.eq(rows, [[true, 2, 1], [true, 1, 2], [true, 0, 3]], "每次：在供选、还可再选、选后份数")
	var full := Mod54Growth.offer(s, on, "up3")
	t.eq([(full["res"]["offer"] as Array).has("scurry"), Mod54Growth.copies(full["state"])], [false, 3], "三份封顶：不再供选")
	var again := Mod54Growth.pick(s, on, "up2", "scurry", "pk2")
	t.eq([again["res"]["replay"], again["res"]["scurry_now"], again["state"] == s], [true, 3, true], "同号重发：原结果，不增份")
	var two := _held(2)
	var a: Dictionary = Mod54Growth.offer(two, on, "up2")["state"]
	var b := Mod54Growth.offer(a, on, "up3")
	t.check((b["res"]["offer"] as Array).has("scurry"), "两份时连开两次升级：都供游走")
	var took := Mod54Growth.pick(b["state"], on, "up2", "scurry", "pk2")
	var stale := Mod54Growth.pick(took["state"], on, "up3", "scurry", "pk3")
	t.eq([stale["ok"], stale["why"], stale["state"] == took["state"], Mod54Growth.copies(stale["state"])], [false, "gone", true, 3],
		"过期选项（另一次升级已拿满）：拒，份数仍 3")
	var other := Mod54Growth.pick(took["state"], on, "up3", "light_step", "pk3b")
	t.eq([other["ok"], other["res"]["scurry_now"], other["res"]["after"]["light_step"]], [true, 3, 1], "改选轻步：照收")
	var sk := Mod54Growth.skip(Mod54Growth.offer(_held(1), on, "up1")["state"], on, "up1")
	t.eq([sk["ok"], sk["res"]["scurry_now"], sk["res"]["scurry_preview"]["left"]], [true, 1, 1], "取消（跳过）：不拿，余量照旧")
	var off := Mod54Config.without([CARD])
	var o2 := Mod54Growth.offer(_held(2), off, "up2")
	var p2 := Mod54Growth.pick(o2["state"], off, "up2", "scurry", "pk2")
	t.eq([(o2["res"]["offer"] as Array).has("scurry"), o2["res"]["off"].get("scurry", ""), p2["why"], Mod54Growth.copies(p2["state"])],
		[false, "disabled", "disabled", 2], "关供选：不列、选拒，已持两份不撤")


static func run_copies(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-54 · 份数交 MOD-38：零至三份第三击补层；关补层只停计数，关供选不改效果")
	var rows: Array = []
	for n in [0, 1, 2, 3]:
		var s := _held(n)
		for off in [[], [CARD], [RAT]]:
			var st := _fight(s, Mod54Config.without(off), "f1", TR.first_wave())
			var w10 := _row(st, "f1", "w10")
			var ff := Mod54Growth.fight_facts(st, "f1")
			rows.append([n, ",".join(off), ff["held"], w10["trigger"], w10["layers_after"], ff["cool"]])
	var want: Array = []
	for n in [0, 1, 2, 3]:
		for off in [[], [CARD], [RAT]]:
			var fire: bool = n > 0 and not off.has(RAT)
			want.append([n, ",".join(off), n, 1 if fire else 0, 1 + n if fire else 1, 40 if fire else -1])
	t.eq(rows, want, "份数、第三击触发、补后层数、冷却（关补层：无计数无冷却，固有一层留）")
	var off_f15: Dictionary = _row(_fight(_held(3), Mod54Config.without([RAT]), "f1", TR.first_wave()), "f1", "f15")
	t.eq([off_f15["pct"], off_f15["src"]], [5, D.SRC_CHANCE], "关补层：普通闪避照常（5%）")
	var keep := Mod54Growth.start(_held(3), Mod54Config.without([RAT]), "f1")
	t.eq([keep["res"]["held"], keep["res"]["cards"], keep["res"]["rat_on"]], [3, {"rat": 3}, false], "关补层：持牌照列")


static func run_t25(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-54 · A2 T25 三份：0 / 5 / 10 补到 4 层，39 / 40 冷却分界，立即与等 0.1 秒在 51 的实损、触发号、取样")
	var on := Mod54Config.from({})
	var s := _held(3)
	var now := _fight(s, on, "now", _events(TR.ROUTE_NOW))
	var wait := _fight(s, on, "wait", _events(TR.ROUTE_WAIT))
	var w10 := _row(now, "now", "w10")
	t.eq([w10["trigger"], w10["layers_before"], w10["layers_after"], w10["cool"]], [1, 1, 4, 40], "第三击（10）：1 → 4 层，冷却到 40")
	var f15 := _row(now, "now", "f15")
	t.eq([f15["pct"], f15["roll"], f15["layers_after"]], [20, 0, 2], "15：20% 掷 0 闪过，余 2 层")
	t.eq([_row(now, "now", "w39")["counted"], _row(wait, "wait", "w40")["counted"]], [false, true], "39 在冷却内不计，40 计")
	t.eq([_row(now, "now", "w50")["trigger"], _row(wait, "wait", "w50")["trigger"]], [0, 2], "只有等 0.1 秒的路线在 50 补层（触发号 2）")
	var a := _row(now, "now", "f51")
	var b := _row(wait, "wait", "f51")
	t.eq([a["pct"], a["roll"], a["src"], a["loss"], b["pct"], b["roll"], b["src"], b["loss"]],
		[10, 20, D.SRC_ROLL_MISS, TR.LOSS, 25, 20, D.SRC_CHANCE, 0], "51 取样：立即 10% 掷 20 中 6；等 25% 掷 20 闪过")
	var fn := Mod54Growth.fight_facts(now, "now")
	var fw := Mod54Growth.fight_facts(wait, "wait")
	t.eq([fn["triggers"], fn["loss"], fn["layers"], fw["triggers"], fw["loss"], fw["layers"]],
		[["T25-w10#1"], TR.LOSS, 2, ["T25-w10#1", "T25-w50#2"], 0, 2], "触发号与实损分出两路（末态都是 2 层）")
	var plain := Mod38RatRules.run(Mod38RatKeys.resolve({}), {"rat": 3}, _events(TR.ROUTE_WAIT))
	t.eq([plain["triggers"], plain["loss"], plain["layers"]], [fw["fired"], fw["loss"], fw["layers"]], "与 MOD-38 直接三份一致")


static func run_retune(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-54 · 有效开关变了才 retune：相同值、别的键不调；清计数、留层与冷却、不补记")
	var on := Mod54Config.from({})
	var first := TR.first_wave()
	var st: Dictionary = Mod54Growth.start(_held(3), on, "f1")["state"]
	for ev in first.slice(0, 2):
		st = Mod54Growth.send(st, "f1", ev)["state"]
	var same := Mod54Growth.retune(st, "f1", Mod54Config.from({RAT: true}))
	var other := Mod54Growth.retune(st, "f1", Mod54Config.without([CARD]))
	t.eq([same["res"]["called"], other["res"]["called"], same["state"] == st, other["state"] == st, st["fights"]["f1"]["state"]["rat_count"]],
		[false, false, true, true, 2], "相同值、改别项：不调，计数仍 2")
	var off := Mod54Growth.retune(st, "f1", Mod54Config.without([RAT]))
	var stop := Mod54Growth.send(off["state"], "f1", first[2])
	t.eq([off["res"]["called"], stop["res"]["counted"], stop["res"]["trigger"], stop["state"]["fights"]["f1"]["state"]["layers"]],
		[true, false, 0, 1], "关：从下一击起不计、不补")
	var back := Mod54Growth.retune(stop["state"], "f1", on)
	var ff := Mod54Growth.fight_facts(back["state"], "f1")
	t.eq([back["res"]["called"], ff["count"], ff["layers"], ff["retunes"]], [true, 0, 1, 2], "再开：计数从 0，层不动，前面的攻击不补记")
	var bad := Mod54Growth.retune(back["state"], "f1", Mod54Config.from({RAT: "y"}))
	t.eq([bad["res"]["called"], bad["res"]["rat_on"]], [true, false], "坏值：只停本项，算一次改变")


static func run_resend(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-54 · 重送、两轮读档、下一场开关都不多记攻击")
	var on := Mod54Config.from({})
	var evs := _events(TR.ROUTE_WAIT)
	var st: Dictionary = Mod54Growth.start(_held(3), on, "f1")["state"]
	for ev in evs.slice(0, 3):
		st = Mod54Growth.send(st, "f1", ev)["state"]
	var again := Mod54Growth.send(st, "f1", evs[2])
	var fa := Mod54Growth.fight_facts(again["state"], "f1")
	t.eq([again["res"]["replay"], again["res"]["trigger"], fa["fired"], fa["count"], fa["layers"]], [true, 1, 1, 0, 4],
		"第三击重送：原回执，不再补、不再计")
	var got := Mod54Run.round_trip(again["state"], on)
	got = Mod54Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	t.eq(Mod54Growth.facts(back) == Mod54Growth.facts(again["state"]), true, "两轮读档：事实一致")
	var rest: Dictionary = back
	var straight: Dictionary = again["state"]
	for ev in evs.slice(3):
		rest = Mod54Growth.send(rest, "f1", ev)["state"]
		straight = Mod54Growth.send(straight, "f1", ev)["state"]
	t.eq(Mod54Growth.fight_facts(rest, "f1"), Mod54Growth.fight_facts(straight, "f1"), "读档后续送：与不中断逐项一致")
	var rr := Mod54Growth.send(back, "f1", evs[1])
	t.eq([rr["res"]["replay"], Mod54Growth.fight_facts(rr["state"], "f1")["count"]], [true, 0], "读档后重送旧攻击：重放，不多记")
	var nxt := Mod54Growth.start(rest, Mod54Config.without([RAT]), "f2")
	var nxt_on := Mod54Growth.start(rest, on, "f2")
	t.eq([nxt["res"]["rat_on"], nxt["res"]["held"], nxt_on["res"]["rat_on"], Mod54Growth.start(nxt["state"], on, "f2")["res"]["replay"]],
		[false, 3, true, true], "下一场按新配置重读；同号已开 = 原开局")
	var f2 := Mod54Growth.fight_facts(_fight(rest, on, "f3", TR.first_wave()), "f3")
	t.eq([f2["count"], f2["fired"]], [0, 1], "下一场自己的计数：不带上一场的攻击")
	var old := Mod54Run.save(rest, Mod54Config.from({}))
	old.erase(Mod54Run.KEY)
	t.eq((Mod54Run.restore(old)[1] as Mod54Config).off_keys(), [] as Array[String], "旧档：键按默认")
