## MOD-53 乘机持牌到首次自主命中（[Mod53Config] [Mod53Seize] [Mod53Run]），共享账本升级牌 + MOD-41 首击。
## 本支不含账本与 MOD-31：只核不在时只拒不写；配套副本（#1859 53e42e932 的账本与 core/run/mod_31/）在时跑全部：
## 未持 / 一份 / 两份同一趟、两键四组合、T26 一份普通 140 敌先动 +4 与抢先 160 我先动 +8、零份与关效果 +0、
## 两份与原牌预览逐项一致、各类出手只算首次自主命中、同号升级重发、预览后关拒旧选改选、开战前份数变化重取、
## 已开战按原回执、换敌换场、两轮存读。
extends RefCounted

const T := preload("res://core/run/faith/p07_trial_initiative.gd")

const CARD := "card.seize"
const WAIT := "combat.wait_hit"
const COMBOS := [[], [CARD], [WAIT], [CARD, WAIT]]


static func _open(cfg: Mod53Config) -> Dictionary:
	return Mod53Seize.open("slot1", "trip1", cfg)["state"]


## 用全开配置从普通升级拿 [param n] 份乘机
static func _held(n: int) -> Dictionary:
	var on := Mod53Config.from({})
	var s := _open(on)
	for i in n:
		s = Mod53Seize.offer(s, on, "up%d" % i)["state"]
		s = Mod53Seize.pick(s, on, "up%d" % i, "seize", "pk%d" % i)["state"]
	return s


static func _absent(t: TestCase) -> bool:
	if Mod53Keys.present():
		return false
	t.eq(Mod53Seize.fight({"ledger": {}}, Mod53Config.from({}), {})["why"], Mod53Keys.WHY_ABSENT, "配套不在：开战拒，本项在配套副本跑")
	return true


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-53 · 账本与 MOD-31 不在：只拒不写，不伪造持牌")
	if Mod53Keys.present():
		t.check(Mod53Config.from({}).c31 != null, "配套副本在：读到 MOD-31 配置")
		return
	var cfg := Mod53Config.from({})
	var o := Mod53Seize.open("slot1", "trip1", cfg)
	var s: Dictionary = o["state"]
	t.eq([o["ok"], o["why"], Mod53Seize.copies(s), Mod53Seize.preview(s)], [false, Mod53Keys.WHY_ABSENT, 0, {}], "开局拒，份数 0")
	for got in [Mod53Seize.offer(s, cfg, "up0"), Mod53Seize.pick(s, cfg, "up0", "seize", "p"), Mod53Seize.fight(s, cfg, {})]:
		t.eq([got["why"], got["state"] == s], [Mod53Keys.WHY_ABSENT, true], "其余操作拒")
	t.eq((s["rec41"]["fights"] as Dictionary).size(), 0, "不开战")


static func run_copies(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-53 · 零 / 一 / 两份 × 两键四组合 × 普通 / 抢先：份数显式交 MOD-41")
	var rows: Array = []
	for n in [0, 1, 2]:
		var s := _held(n)
		for off in COMBOS:
			var cfg := Mod53Config.without(off)
			for rush in [false, true]:
				var f: Dictionary = Mod53Seize.fight(s, cfg, {"want_rush": rush})["res"]
				rows.append([n, ",".join(off), rush, f["copies"], f["eff"], f["left"], f["actual"], f["first_wait"]])
	var want: Array = []
	for n in [0, 1, 2]:
		for off in COMBOS:
			var eff: int = 0 if off.has(WAIT) else n
			want.append([n, ",".join(off), false, n, eff, 140, "foe", eff * 4])
			want.append([n, ",".join(off), true, n, eff, 160, "me", eff * 8])
	t.eq(rows, want, "份数、有效份数、敌余、先动、首击乘机（关供选不改效果，关效果 0）")
	var on := Mod53Config.from({})
	var one: Dictionary = Mod53Seize.fight(_held(1), on, {})["res"]
	var rush1: Dictionary = Mod53Seize.fight(_held(1), on, {"want_rush": true})["res"]
	t.eq([one["left"], one["actual"], one["first_wait"], rush1["left"], rush1["actual"], rush1["first_wait"]], [140, "foe", 4, 160, "me", 8],
		"T26 一份：普通 140 敌先动 +4，抢先 160 我先动 +8")
	var zero: Dictionary = Mod53Seize.fight(_held(0), on, {})["res"]
	t.eq([zero["copies"], zero["eff"], zero["first_wait"], zero["wait_total"]], [0, 0, 0, 0], "零份显式交 0：不落到默认一份")


static func run_preview(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-53 · 原牌预览与实际首击逐项一致；关供选只挡新供选，不撤已持")
	var on := Mod53Config.from({})
	for n in [0, 1]:
		var s := _held(n)
		var o := Mod53Seize.offer(s, on, "up%d" % n)
		var p: Dictionary = o["res"]["seize_preview"]
		var s2: Dictionary = Mod53Seize.pick(o["state"], on, "up%d" % n, "seize", "pk%d" % n)["state"]
		var plain: Dictionary = Mod53Seize.fight(s2, on, {})["res"]
		var rush: Dictionary = Mod53Seize.fight(s2, on, {"want_rush": true})["res"]
		var before: Dictionary = Mod53Seize.fight(s, on, {})["res"]
		var before_r: Dictionary = Mod53Seize.fight(s, on, {"want_rush": true})["res"]
		t.eq([p["now"], p["then"]], [[before["first_wait"], before_r["first_wait"]], [plain["first_wait"], rush["first_wait"]]],
			"%d → %d 份：预览 now / then = 实际（敌先动, 我先动）" % [n, n + 1])
	var two := _held(2)
	var off := Mod53Config.without([CARD])
	var o2 := Mod53Seize.offer(two, off, "up2")
	t.eq([(o2["res"]["offer"] as Array).has("seize"), o2["res"]["off"].get("seize", ""), Mod53Seize.copies(o2["state"])],
		[false, "disabled", 2], "关供选：新升级不列乘机，已持两份不撤")
	t.eq(Mod53Seize.fight(o2["state"], off, {"want_rush": true})["res"]["first_wait"], 16, "关供选：两份照算 +16")
	var off_w := Mod53Config.without([WAIT])
	var o3 := Mod53Seize.offer(two, off_w, "up2")
	t.eq([(o3["res"]["offer"] as Array).has("seize"), o3["res"]["seize_preview"]["then"]], [true, [12, 24]], "关效果：供选照列，预览照原牌")


static func run_upgrade(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-53 · 同号升级重发不增份；预览后关拒旧选、改选合法牌保留")
	var on := Mod53Config.from({})
	var s := _open(on)
	var o := Mod53Seize.offer(s, on, "up0")
	var p := Mod53Seize.pick(o["state"], on, "up0", "seize", "pk0")
	var again := Mod53Seize.pick(p["state"], on, "up0", "seize", "pk0")
	t.eq([again["ok"], again["res"]["replay"], again["res"]["seize_now"], again["state"] == p["state"]], [true, true, 1, true],
		"同请求重发：原结果，仍一份")
	t.eq(Mod53Seize.pick(p["state"], on, "up0", "seize", "pk9")["why"], "picked", "同一升级换请求再选：拒")
	var reopen := Mod53Seize.offer(p["state"], on, "up0")
	t.eq([reopen["res"]["replay"], reopen["state"]["ledger"]["ups_opened"]], [true, 1], "同号重开：原记录，不另开")
	var o1 := Mod53Seize.offer(p["state"], on, "up1")
	var off := Mod53Config.without([CARD])
	var refused := Mod53Seize.pick(o1["state"], off, "up1", "seize", "pk1")
	t.eq([refused["ok"], refused["why"], refused["state"] == o1["state"]], [false, "disabled", true], "预览后关乘机：旧选拒，不扣不加")
	var other := Mod53Seize.pick(o1["state"], off, "up1", "light_step", "pk1b")
	t.eq([other["ok"], other["res"]["seize_now"], other["state"]["ledger"]["cards"].get("light_step", 0)], [true, 1, 1],
		"改选轻步：照收，乘机仍一份")


static func run_timing(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-53 · 开战前份数变化重取；已开战按原回执；重复命中不再发放")
	var on := Mod53Config.from({})
	var s := _held(1)
	var f1 := Mod53Seize.fight(s, on, {"req": "f1"})
	var s2: Dictionary = Mod53Seize.pick(Mod53Seize.offer(f1["state"], on, "up1")["state"], on, "up1", "seize", "pk1")["state"]
	var re := Mod53Seize.fight(s2, Mod53Config.without([WAIT]), {"req": "f1"})
	t.eq([re["res"]["replay"], re["res"]["copies"], re["res"]["first_wait"], re["state"] == s2], [true, 1, 4, true],
		"已开战同号：原回执（一份 +4），之后升级与关效果都不重算")
	var f2 := Mod53Seize.fight(s2, on, {"req": "f2"})
	t.eq([f2["res"]["copies"], f2["res"]["first_wait"]], [2, 8], "升级后开新一场：按两份重取 +8")
	var rs: Dictionary = Mod53Seize.fight(s, on, {"req": "f3", "resend": ["m1", "m1"]})["res"]
	t.eq([rs["first_wait"], rs["wait_total"], (rs["waits"] as Array).size(), (rs["lines"] as Array).size()], [4, 4, 2, 6], "首击事件重送两次：两行重放不计，只发一次")


static func run_events(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-53 · 只算首次自主命中：偷袭、首击落空后再中、敌出手被闪、反击与追加")
	var on := Mod53Config.from({})
	var s := _held(1)
	var rows: Array = []
	for scene in [T.SC_MAIN, T.SC_MISS, T.SC_DODGED, T.SC_EXTRA]:
		var f: Dictionary = Mod53Seize.fight(s, on, {"scene": scene})["res"]
		var got: Array = []
		for l in f["lines"]:
			got.append("%s:%d" % [String(l["id"]), int(l["wait"])])
		rows.append([scene, " ".join(got), f["first_hit"], f["wait_total"]])
	t.eq(rows, [[T.SC_MAIN, "a1:0 f1:0 m1:4 m2:0", 24, 4], [T.SC_MISS, "a1:0 f1:0 m1:0 m2:4", 45, 4],
		[T.SC_DODGED, "a1:0 f1:0 m1:4 m2:0", 24, 4], [T.SC_EXTRA, "a1:0 e1:0 f1:0 c1:0 m1:4 m2:0", 24, 4]],
		"逐事件乘机（偷袭 a1、追加 e1、反击 c1 不算；敌出手被闪也算已出手，+4）")


static func run_switch(t: TestCase) -> void:
	if _absent(t):
		return
	t.begin("MOD-53 · 换敌、换场各是新一场；两轮存读")
	var on := Mod53Config.from({})
	var s := _held(1)
	var a := Mod53Seize.fight(s, on, {"enemy": "E1", "req": "f1"})
	var b := Mod53Seize.fight(a["state"], on, {"enemy": "E2", "req": "f1"})
	var c := Mod53Seize.fight(b["state"], on, {"enemy": "E1", "scene": T.SC_TIE_ME, "want_rush": true, "req": "f1"})
	t.eq([a["res"]["replay"], b["res"]["replay"], b["res"]["first_wait"], c["res"]["replay"], c["res"]["first_wait"],
		(c["state"]["rec41"]["fights"] as Dictionary).size()], [false, false, 4, false, 8, 3], "换敌、换场：各自首击各算一次")
	var cfg := Mod53Config.from({WAIT: "yes", CARD: true})
	var got := Mod53Run.round_trip(c["state"], cfg)
	got = Mod53Run.round_trip(got[0], got[1])
	var back: Dictionary = got[0]
	var c2: Mod53Config = got[1]
	t.eq([Mod53Seize.facts(back) == Mod53Seize.facts(c["state"]), c2.c41.why_off(&"combat.wait_hit"), Mod53Seize.copies(back)],
		[true, "invalid", 1], "读回一致（坏值只停乘机效果）")
	var rp := Mod53Seize.fight(back, c2, {"enemy": "E2", "req": "f1"})
	t.eq([rp["res"]["replay"], rp["res"]["first_wait"]], [true, 4], "读回后同号：原回执")
	t.eq(Mod53Seize.fight(back, c2, {"enemy": "E3", "req": "f1"})["res"]["first_wait"], 0, "读回后新一场：坏值 = 关效果 0")
	var old := Mod53Run.save(s, Mod53Config.from({}))
	old.erase(Mod53Run.KEY)
	t.eq((Mod53Run.restore(old)[1] as Mod53Config).off_keys(), [] as Array[String], "旧档：键按默认")
