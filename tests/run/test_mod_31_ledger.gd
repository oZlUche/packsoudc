## MOD-31 七张牌供选与休息补次开关（[Mod31Config] [Mod31Ledger] [Mod31Run]），全部在 L2-14 原账本与原七牌服务上跑：
## 默认全开与原服务逐字一致；各关一张只少这一张供选，已持份数与已加上限不动；预览后关 = 旧选择拒、可改选；成功后重发回原结果；
## 留一手只在首次实付后起；轻步计到 8、游走与踩点三份；补次关着不拦休息、不给回、重开不补发；满额、取消、同号重发；
## 新趟 3/3 → 2 → 1 → 0；升级中切信仰；旧档不补满；写入失败回滚；两次存读。
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")


static func _cfg(off: Array) -> Mod31Config:
	return Mod31Config.without(off)


static func _ctx(s: Dictionary) -> Dictionary:
	return {"generic": P.GENERIC, "base": C.LAYERS_BASE, "insight": 0, "faith": String(s.get("faith", ""))}


static func _lr(s: Dictionary) -> Array:
	return [int(s["left"]), int(s["cap"])]


## 一趟：E2 偷袭（2）、E1 偷中拿走整理、溜走（0）
static func _spent_run() -> P07ActionLedgerPractice:
	var p := P.open()
	p.enter("E2")
	p.confirm(L.A_AMBUSH)
	p.won()
	p.enter("E1")
	p.confirm(L.A_STEAL)
	p.take()
	p.tidy()
	p.confirm(L.A_SLIP)
	return p


static func run_config(t: TestCase) -> void:
	t.begin("MOD-31 · 配置：未设置全开；false 关；非布尔只停本项；原账本不在全关；未知键留；七张牌按原 ID")
	t.check(Mod31Keys.present(), "L2-14：账本与七牌服务在")
	t.eq(_cfg([]).off_keys(), [] as Array[String], "默认全开")
	var c := Mod31Config.from({"card.scurry": false, "rest.refill": "no", "zz": 1})
	t.eq([c.off_keys(), c.reasons[Mod31Keys.REST], c.unknown], [["card.scurry", "rest.refill"] as Array[String], "invalid", {"zz": 1}], "关游走；补次坏值只停本项；未知键留")
	t.eq(Mod31Config.from({}, false).off_keys().size(), 8, "原账本不在：八项全关")
	var ids: Array = []
	for k in Mod31Keys.CARD_KEYS:
		ids.append(Mod31Keys.card_of(k))
	t.eq(ids, Array(C.CARDS), "七个键对七个原 ID，顺序同原供选")
	t.eq([Mod31Keys.key_of("card_hp_flat"), c.why_off("card_hp_flat")], [&"", ""], "通用牌不归本表")
	var back := Mod31Config.from_dict(c.to_dict())
	t.eq([back.off_keys(), back.reasons[Mod31Keys.REST]], [c.off_keys(), "invalid"], "读回一致")


static func run_default_parity(t: TestCase) -> void:
	t.begin("MOD-31 · 默认全开：开升级、选牌、跳过、休息与原服务逐字一致")
	var on := _cfg([])
	var p := _spent_run()
	t.eq(_lr(p.s), [0, 3], "新趟 3/3：偷袭、偷取、付费溜走后依次剩 2、1、0（终 0/3）")
	var a := p.s
	var b := p.s
	var rec := Mod31Ledger.fresh_rec()
	for i in 4:
		var id := "R1:lv%d:1" % (i + 2)
		var ra := Mod31Ledger.open_up(a, on, id, _ctx(a))
		var rb := C.open_up(b, id, _ctx(b))
		t.eq([ra["res"]["offer"], ra["res"]["off"]], [rb["res"]["offer"], {}], "升级 %d：供选同原" % i)
		a = ra["state"]
		b = rb["state"]
		var card: String = [C.C_KEEP, C.C_SCURRY, "card_hp_flat", ""][i]
		if card == "":
			a = Mod31Ledger.skip(a, id)["state"]
			b = C.skip(b, id)["state"]
		else:
			a = Mod31Ledger.pick(a, on, id, card, "pk" + id, _ctx(a))["state"]
			b = C.pick(b, id, card, "pk" + id, _ctx(b))["state"]
		var rr := Mod31Ledger.rest(a, on, rec, "rest:%d" % i)
		a = rr["state"]
		rec = rr["rec"]
		b = L.rest(b, "rest:%d" % i)["state"]
	t.eq(L.to_text(a), L.to_text(b), "四次升级 + 四次休息后账本逐字一致")


static func run_each_card(t: TestCase) -> void:
	t.begin("MOD-31 · 各关一张：只少这一张供选；关着选它拒、升级仍开、可改选；已持份数与已加上限不动")
	var p := _spent_run()
	var s0: Dictionary = Mod31Ledger.pick(Mod31Ledger.open_up(p.s, _cfg([]), "u0", _ctx(p.s))["state"], _cfg([]), "u0", C.C_KEEP, "k0", _ctx(p.s))["state"]
	t.eq([_lr(s0), C.copies(s0, C.C_KEEP)], [[1, 4], 1], "留一手：上限与余量各加一（0/3 → 1/4）")
	for key in Mod31Keys.CARD_KEYS:
		var cfg := _cfg([key])
		var card := Mod31Keys.card_of(key)
		var r := Mod31Ledger.open_up(s0, cfg, "u1", _ctx(s0))
		var raw := C.open_up(s0, "u1", _ctx(s0))
		var want: Array = (raw["res"]["offer"] as Array).filter(func(x: Variant) -> bool: return String(x) != card)
		t.eq([r["res"]["offer"], (r["res"]["off"] as Dictionary).keys(), L.to_text(r["state"]) == L.to_text(raw["state"])],
			[want, [card], true], "%s：供选只少它；记下的升级与原服务同" % card)
		var no := Mod31Ledger.pick(r["state"], cfg, "u1", card, "q", _ctx(s0))
		t.eq([no["ok"], no["why"], String(((no["state"] as Dictionary)["ups"] as Dictionary)["u1"]["state"])], [false, "disabled", C.UP_OPEN], "%s：选它拒，升级仍开" % card)
		var other := C.C_MOMENTUM if card != C.C_MOMENTUM else C.C_SEIZE
		var yes := Mod31Ledger.pick(no["state"], cfg, "u1", other, "q2", _ctx(s0))
		t.eq([yes["ok"], C.copies(yes["state"], other)], [true, 1], "%s：改选 %s 成" % [card, other])
		t.eq([_lr(yes["state"]), C.copies(yes["state"], C.C_KEEP)], [[1, 4], 1], "%s：已加的上限与已持份数不动" % card)


static func run_offer_rules(t: TestCase) -> void:
	t.begin("MOD-31 · 原供选规则照旧：留一手只在首次实付后；免费逃不算；轻步计到 8；游走、踩点三份；同号重开同过滤")
	var on := _cfg([])
	var s := L.fresh("R1")
	var r := Mod31Ledger.open_up(s, on, "a", _ctx(s))
	t.check(not (r["res"]["offer"] as Array).has(C.C_KEEP), "没实付：没有留一手")
	s = Mod31Ledger.skip(r["state"], "a")["state"]
	s = L.enter(s, "e")["state"]
	s = L.request(s, {"req": "f", "enc": 1, "ver": int(s["ver"]), "act": L.A_FREE, "input": L.IN_STAY})["state"]
	r = Mod31Ledger.open_up(s, on, "b", _ctx(s))
	t.check(not (r["res"]["offer"] as Array).has(C.C_KEEP), "免费逃不算实付")
	s = Mod31Ledger.skip(r["state"], "b")["state"]
	s = L.rechallenge(s)["state"]
	s = L.request(s, {"req": "a1", "enc": int(L.enc(s)["no"]), "ver": int(s["ver"]), "act": L.A_AMBUSH})["state"]
	r = Mod31Ledger.open_up(s, on, "c", _ctx(s))
	t.check((r["res"]["offer"] as Array).has(C.C_KEEP), "首次实付后的下一次升级起：有留一手")
	t.eq(Mod31Ledger.open_up(r["state"], _cfg([Mod31Keys.KEEP]), "c", _ctx(s))["res"]["offer"],
		(r["res"]["offer"] as Array).filter(func(c: Variant) -> bool: return c != C.C_KEEP), "同号重开：原记录，按现开关过滤")
	var x: Dictionary = r["state"]
	var n := 0
	for i in 9:
		var id := "L%d" % i
		var o := Mod31Ledger.open_up(x, on, id, _ctx(x))
		x = o["state"]
		if not (o["res"]["offer"] as Array).has(C.C_LIGHT):
			Mod31Ledger.skip(x, id)
			break
		x = Mod31Ledger.pick(x, on, id, C.C_LIGHT, id, _ctx(x))["state"]
		n += 1
	t.eq([n, C.opening_layers(x)], [7, 8], "轻步：先天 1 + 7 份到 8 层后不再供选")
	for card in [C.C_SCURRY, C.C_CASE]:
		var y: Dictionary = r["state"]
		var got := 0
		for i in 5:
			var id := "%s%d" % [card, i]
			var o := Mod31Ledger.open_up(y, on, id, _ctx(y))
			y = o["state"]
			if (o["res"]["offer"] as Array).has(card):
				y = Mod31Ledger.pick(y, on, id, card, id, _ctx(y))["state"]
				got += 1
		t.eq(got, 3, "%s：至多三份" % card)


static func run_pick_twice(t: TestCase) -> void:
	t.begin("MOD-31 · 一次升级只结算一次：预览后关 = 旧选择拒、改选合法牌；成功后重发（关着也）回原结果")
	var on := _cfg([])
	var p := _spent_run()
	var s: Dictionary = Mod31Ledger.open_up(p.s, on, "u", _ctx(p.s))["state"]
	var off := _cfg([Mod31Keys.SEIZE])
	t.eq(String(Mod31Ledger.pick(s, off, "u", C.C_SEIZE, "q1", _ctx(s))["why"]), "disabled", "预览后关乘机：旧选择拒")
	var ok := Mod31Ledger.pick(s, off, "u", C.C_SEE, "q1", _ctx(s))
	t.eq([ok["ok"], C.copies(ok["state"], C.C_SEE)], [true, 1], "同请求号改选看破：成")
	var again := Mod31Ledger.pick(ok["state"], _cfg([Mod31Keys.SEE]), "u", C.C_SEE, "q1", _ctx(s))
	t.eq([again["ok"], again["res"]["replay"], C.copies(again["state"], C.C_SEE), L.to_text(again["state"]) == L.to_text(ok["state"])],
		[true, true, 1, true], "成功后重发（看破已关）：回原结果，不再加份")
	t.eq(String(Mod31Ledger.pick(ok["state"], on, "u", C.C_SEIZE, "q9", _ctx(s))["why"]), C.X_PICKED, "同一升级再选：原服务拒")
	var g := Mod31Ledger.pick(Mod31Ledger.open_up(ok["state"], _cfg(Mod31Keys.CARD_KEYS), "v", _ctx(s))["state"], _cfg(Mod31Keys.CARD_KEYS), "v", "card_hp_flat", "g", _ctx(s))
	t.eq([g["ok"], (Mod31Ledger.view_up(g["state"], _cfg(Mod31Keys.CARD_KEYS), "v")["offer"] as Array)], [true, []], "七张全关：通用牌照选，供选里七张都不在")


static func run_rest(t: TestCase) -> void:
	t.begin("MOD-31 · 补次开关：关着休息照常、不给回、不写账本；重开不补发；满额、取消、同号重发照原")
	var on := _cfg([])
	var off := _cfg([Mod31Keys.REST])
	var p := _spent_run()
	var s := p.s
	var rec := Mod31Ledger.fresh_rec()
	var r := Mod31Ledger.rest(s, off, rec, "r1")
	t.eq([r["ok"], r["why"], r["res"]["gained"], L.to_text(r["state"]) == L.to_text(s)], [true, "disabled", 0, true], "关着：休息照常，不给回，账本逐字不变")
	rec = r["rec"]
	var again := Mod31Ledger.rest(s, on, rec, "r1")
	t.eq([again["ok"], again["why"], _lr(again["state"])], [false, L.X_REST_SEEN, [0, 3]], "重开后同一休息：不补发")
	var r2 := Mod31Ledger.rest(s, on, rec, "r2")
	t.eq([r2["res"]["gained"], _lr(r2["state"])], [1, [1, 3]], "新的休息：给回 1")
	var r3 := Mod31Ledger.rest(r2["state"], on, r2["rec"], "r2")
	t.eq(r3["why"], L.X_REST_SEEN, "同号重发：原服务的已结算")
	t.eq(Mod31Ledger.rest(r2["state"], off, r2["rec"], "r3", true)["why"], L.X_CANCELLED, "取消：照原（关着也一样）")
	var full := L.fresh("R9")
	var f := Mod31Ledger.rest(full, on, Mod31Ledger.fresh_rec(), "rf")
	t.eq([f["res"]["gained"], _lr(f["state"])], [0, [3, 3]], "满额：照原不给、不存")


static func run_switch_old_write(t: TestCase) -> void:
	t.begin("MOD-31 · 升级中切信仰照选；旧档不补满；写入失败回滚到原状态")
	var on := _cfg([])
	var p := _spent_run()
	var s: Dictionary = Mod31Ledger.open_up(p.s, on, "u", _ctx(p.s))["state"]
	s = C.switch(s, "faith", "sun")["state"]
	var r := Mod31Ledger.pick(s, on, "u", C.C_MOMENTUM, "q", _ctx(s))
	t.eq([r["ok"], C.copies(r["state"], C.C_MOMENTUM)], [true, 1], "升级中切信仰：照选，不重发")
	t.eq(_lr(C.from_old("R1", 1)), [1, 3], "旧档剩 1：1/3，不补满")
	var att := L.attempt(s, Mod31Ledger.pick(s, on, "u", C.C_SEIZE, "q2", _ctx(s)), false)
	t.eq([att["ok"], att["why"], L.to_text(att["state"]) == L.to_text(s)], [false, L.X_WRITE, true], "写入失败：回原状态，可再发")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-31 · 两次存读：账本、开关、已消费休息号读回一致；旧档无 mod31 = 全开")
	var cfg := Mod31Config.from({"card.case_mark": false, "rest.refill": false})
	var p := _spent_run()
	var r := Mod31Ledger.rest(p.s, cfg, Mod31Ledger.fresh_rec(), "r1")
	var got := Mod31Run.round_trip(r["state"], cfg, r["rec"])
	got = Mod31Run.round_trip(got[0], got[1], got[2])
	t.eq([L.to_text(got[0]), (got[1] as Mod31Config).off_keys(), got[2]], [L.to_text(r["state"]), cfg.off_keys(), {"rests_off": ["r1"]}], "读回一致")
	t.eq(String(Mod31Ledger.rest(got[0], _cfg([]), got[2], "r1")["why"]), L.X_REST_SEEN, "读回后重开：不补发")
	var old := Mod31Run.restore({"ledger": L.to_text(p.s)})
	t.eq([(old[1] as Mod31Config).off_keys(), old[2]], [[] as Array[String], {"rests_off": []}], "旧档：全开")
