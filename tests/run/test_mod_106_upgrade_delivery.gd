## MOD-106 升级来源到背包的安全移交（[Mod106Delivery] [Mod106Run]），在 L2-14 原账本、MOD-31 与 MOD-89 上跑：
## 锁内连发两笔、接口关后切回、来源签收失败、背包领取前后各存读两轮；旧机会不丢、不提前发牌、不重复抽取，
## 关项回退无战中操作；确认和跳过各只结清一次。
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")
const C := preload("res://core/run/faith/p07_action_ledger_cards.gd")
const P := preload("res://core/run/faith/p07_action_ledger_practice.gd")
const I := preload("res://core/run/mod_89/mod89_inbox.gd")
const T89 := preload("res://tests/run/test_mod_89_upgrade_inbox.gd")
const D := preload("res://core/run/mod_106/mod106_delivery.gd")


static func off() -> Mod89Config:
	return Mod89Config.from({"upgrade.inbox": false})


static func _offer(src: Dictionary, opp: String, phase: String) -> Dictionary:
	return D.offer(src, T89._ev(opp, phase))["src"]


static func _id(opp: String) -> String:
	return I.id_of(T89._ev(opp, ""))


static func _rows(ib: Dictionary) -> Array:
	return (ib["rows"] as Array).map(func(r: Dictionary) -> String: return String(r["opp"]))


static func run_offer(t: TestCase) -> void:
	t.begin("MOD-106 · 来源记机会：按存档、趟、来源、机会号去重；缺项拒绝")
	var a := D.offer(D.fresh(), T89._ev("A", I.P_BATTLE))
	t.eq([a["ok"], D.unsigned(a["src"])], [true, 1], "recorded")
	var again := D.offer(a["src"], T89._ev("A", I.P_BAG))
	t.eq([again["ok"], again["why"], JSON.stringify(again["src"])], [false, D.X_DUP, JSON.stringify(a["src"])], "same chance in another phase: dup")
	t.eq(D.offer(a["src"], T89._ev("A", I.P_BAG, "boss"))["ok"], true, "other source: new")
	t.eq(D.offer(D.fresh(), {"save": "S1", "trip": "R1", "source": "lv", "opp": "", "phase": I.P_BAG})["why"], D.X_BAD, "no opp")
	t.eq(D.offer(D.fresh(), {"save": "S1", "trip": "R1", "source": "lv", "opp": "A", "phase": "x"})["why"], D.X_BAD, "bad phase")


static func run_two_in_lock(t: TestCase) -> void:
	t.begin("MOD-106 · 接口开：战斗锁内连发两笔只进待领队，不开升级；回背包按到达顺序领")
	var st := T89._stages()
	var p := P.open()
	var src := _offer(_offer(D.fresh(), "A", I.P_BATTLE), "B", I.P_BATTLE)
	var s: Dictionary = st[I.P_BATTLE]
	var d := D.deliver(s, T89.all31(), src, I.fresh(), T89.on(), I.P_BATTLE, p.ctx())
	t.eq([d["ok"], d["handed"].size(), d["signed"].size(), D.unsigned(d["src"])], [true, 2, 2, 0], "both handed and signed")
	t.eq([int(d["state"]["ups_opened"]), JSON.stringify(d["state"])], [int(s["ups_opened"]), JSON.stringify(s)], "ledger untouched in battle")
	t.eq(_rows(d["inbox"]), ["A", "B"], "inbox in arrival order")
	t.eq(I.open_up(s, T89.all31(), d["inbox"], T89.on(), I.P_BATTLE, p.ctx())["why"], I.X_LOCKED, "no offer during battle")
	var d2 := D.deliver(s, T89.all31(), d["src"], d["inbox"], T89.on(), I.P_BATTLE, p.ctx())
	t.eq([d2["handed"].size(), JSON.stringify(d2["inbox"])], [0, JSON.stringify(d["inbox"])], "deliver again: nothing new")
	var o := I.open_up(p.s, T89.all31(), d["inbox"], T89.on(), I.P_BAG, p.ctx())
	t.eq([o["ok"], o["row"]["opp"]], [true, "A"], "bag: A first")
	var pk := I.pick(o["state"], T89.all31(), o["inbox"], T89.on(), I.P_BAG, _id("A"), C.C_SEIZE, "r1", p.ctx())
	t.eq([pk["ok"], I.head(pk["inbox"])["opp"], C.copies(pk["state"], C.C_SEIZE)], [true, "B", 1], "A picked once, B next")


static func run_off_locked_and_direct(t: TestCase) -> void:
	t.begin("MOD-106 · 接口关：锁内一笔不交、不供选；背包里交原流程，一次一笔；确认、跳过各结清一次")
	var st := T89._stages()
	var p := P.open()
	var src := _offer(D.fresh(), "A", I.P_BATTLE)
	for ph in [I.P_PICK, I.P_TIDY, I.P_FORCED, I.P_BATTLE, I.P_BEG]:
		var s: Dictionary = st[ph]
		var lk := D.deliver(s, T89.all31(), src, I.fresh(), off(), ph, p.ctx())
		t.eq([lk["why"], JSON.stringify(lk["state"]), JSON.stringify(lk["src"])], [D.X_LOCKED, JSON.stringify(s), JSON.stringify(src)], "%s: nothing handed" % ph)
	var d := D.deliver(p.s, T89.all31(), src, I.fresh(), off(), I.P_BAG, p.ctx())
	t.eq([d["ok"], int(d["state"]["ups_opened"]), D.find(d["src"], _id("A"))["via"]], [true, int(p.s["ups_opened"]) + 1, D.VIA_DIRECT], "bag: handed to the original flow")
	t.eq(I.waiting(d["inbox"]), 0, "inbox untouched")
	var src2 := _offer(d["src"], "B", I.P_BAG)
	var busy := D.deliver(d["state"], T89.all31(), src2, d["inbox"], off(), I.P_BAG, p.ctx())
	t.eq([busy["why"], int(busy["state"]["ups_opened"])], [D.X_BUSY, int(d["state"]["ups_opened"])], "one at a time")
	var bad := D.pick_direct(d["state"], T89.all31(), src2, _id("A"), C.C_SEIZE, "r1", p.ctx(), false)
	t.eq([bad["why"], JSON.stringify(bad["state"]), JSON.stringify(bad["src"])], [D.X_WRITE, JSON.stringify(d["state"]), JSON.stringify(src2)], "write fail: nothing changed")
	var pk := D.pick_direct(d["state"], T89.all31(), src2, _id("A"), C.C_SEIZE, "r1", p.ctx())
	t.eq([pk["ok"], C.copies(pk["state"], C.C_SEIZE)], [true, 1], "picked once")
	var re := D.pick_direct(pk["state"], T89.all31(), pk["src"], _id("A"), C.C_SEIZE, "r1", p.ctx())
	t.eq([re["ok"], C.copies(re["state"], C.C_SEIZE), JSON.stringify(re["src"])], [true, 1, JSON.stringify(pk["src"])], "same request: original result")
	t.eq(D.pick_direct(pk["state"], T89.all31(), pk["src"], _id("A"), C.C_SEE, "r2", p.ctx())["why"], D.X_DONE, "other request: settled")
	t.eq(D.skip_direct(pk["state"], pk["src"], _id("A"))["why"], D.X_DONE, "skip after pick: settled")
	var nb := D.deliver(pk["state"], T89.all31(), pk["src"], d["inbox"], off(), I.P_BAG, p.ctx())
	t.eq([nb["ok"], nb["handed"]], [true, [_id("B")]], "next one after settle")
	var sk := D.skip_direct(nb["state"], nb["src"], _id("B"))
	t.eq([sk["ok"], D.skip_direct(sk["state"], sk["src"], _id("B"))["why"]], [true, D.X_DONE], "skip once")
	t.eq(D.pick_direct(sk["state"], T89.all31(), sk["src"], _id("B"), C.C_SEE, "r3", p.ctx())["why"], D.X_DONE, "pick after skip: settled")
	t.eq(D.skip_direct(sk["state"], sk["src"], "nope")["why"], D.X_NOT_DIRECT, "unknown")


static func run_switch_back(t: TestCase) -> void:
	t.begin("MOD-106 · 接口关后切回：旧队列保留，直交的那笔不再进队，恢复后按到达顺序领")
	var p := P.open()
	var a := D.deliver(p.s, T89.all31(), _offer(D.fresh(), "A", I.P_BATTLE), I.fresh(), T89.on(), I.P_BATTLE, p.ctx())
	var b := D.deliver(a["state"], T89.all31(), _offer(a["src"], "B", I.P_BAG), a["inbox"], off(), I.P_BAG, p.ctx())
	t.eq([_rows(b["inbox"]), D.find(b["src"], _id("B"))["via"]], [["A"], D.VIA_DIRECT], "off: A stays queued, B direct")
	t.eq(I.open_up(b["state"], T89.all31(), b["inbox"], off(), I.P_BAG, p.ctx())["why"], off().why(), "off: queued A waits")
	var pb := D.pick_direct(b["state"], T89.all31(), b["src"], _id("B"), C.C_SEE, "rb", p.ctx())
	var c := D.deliver(pb["state"], T89.all31(), _offer(pb["src"], "C", I.P_FORCED), b["inbox"], T89.on(), I.P_BAG, p.ctx())
	t.eq(_rows(c["inbox"]), ["A", "C"], "back on: C queued after A, B not re-queued")
	var o := I.open_up(c["state"], T89.all31(), c["inbox"], T89.on(), I.P_BAG, p.ctx())
	t.eq([o["row"]["opp"], int(o["state"]["ups_opened"])], ["A", int(pb["state"]["ups_opened"]) + 1], "A first, one new draw")


static func run_sign_fail(t: TestCase) -> void:
	t.begin("MOD-106 · 来源签收失败：只补签，不再移交、不重复抽取")
	var p := P.open()
	var no := func(_r: Dictionary) -> bool: return false
	var src := _offer(D.fresh(), "A", I.P_BEG)
	var d := D.deliver(p.s, T89.all31(), src, I.fresh(), T89.on(), I.P_BEG, p.ctx(), no)
	t.eq([d["handed"], d["signed"], D.find(d["src"], _id("A"))["state"], I.waiting(d["inbox"])], [[_id("A")], [], D.S_HANDED, 1], "inbox: handed, not signed")
	var d2 := D.deliver(p.s, T89.all31(), d["src"], d["inbox"], T89.on(), I.P_BEG, p.ctx())
	t.eq([d2["handed"], d2["signed"], (d2["inbox"]["rows"] as Array).size(), int(d2["inbox"]["seq"])], [[], [_id("A")], 1, 1], "re-sign only")
	var e := D.deliver(p.s, T89.all31(), src, I.fresh(), off(), I.P_BAG, p.ctx(), no)
	var opened := int(e["state"]["ups_opened"])
	var e2 := D.deliver(e["state"], T89.all31(), e["src"], e["inbox"], off(), I.P_BAG, p.ctx())
	t.eq([e2["handed"], e2["signed"], int(e2["state"]["ups_opened"])], [[], [_id("A")], opened], "direct: re-sign, no second draw")


static func run_save_twice(t: TestCase) -> void:
	t.begin("MOD-106 · 背包领取前后各存读两轮：旧机会不丢、供选不重抽、确认只一次；旧档 = 空来源表")
	var p := P.open()
	var st := T89._stages()
	var d := D.deliver(st[I.P_BATTLE], T89.all31(), _offer(_offer(D.fresh(), "A", I.P_BATTLE), "B", I.P_BATTLE), I.fresh(), T89.on(), I.P_BATTLE, p.ctx())
	var cur := [p.s, T89.all31(), Mod31Ledger.fresh_rec(), d["inbox"], T89.on(), d["src"]]
	for i in 2:
		cur = Mod106Run.round_trip(cur[0], cur[1], cur[2], cur[3], cur[4], cur[5])
		t.eq([_rows(cur[3]), D.unsigned(cur[5]), (cur[5]["rows"] as Array).size()], [["A", "B"], 0, 2], "before claim, load %d" % i)
	var o := I.open_up(cur[0], cur[1], cur[3], cur[4], I.P_BAG, p.ctx())
	cur = [o["state"], cur[1], cur[2], o["inbox"], cur[4], cur[5]]
	for i in 2:
		cur = Mod106Run.round_trip(cur[0], cur[1], cur[2], cur[3], cur[4], cur[5])
		var again := I.open_up(cur[0], cur[1], cur[3], cur[4], I.P_BAG, p.ctx())
		t.eq([again["res"]["offer"], int(again["state"]["ups_opened"])], [o["res"]["offer"], int(o["state"]["ups_opened"])], "offered, load %d: no redraw" % i)
	var pk := I.pick(cur[0], cur[1], cur[3], cur[4], I.P_BAG, _id("A"), C.C_SEIZE, "r1", p.ctx())
	cur = [pk["state"], cur[1], cur[2], pk["inbox"], cur[4], cur[5]]
	for i in 2:
		cur = Mod106Run.round_trip(cur[0], cur[1], cur[2], cur[3], cur[4], cur[5])
		var re := I.pick(cur[0], cur[1], cur[3], cur[4], I.P_BAG, _id("A"), C.C_SEIZE, "r1", p.ctx())
		t.eq([C.copies(re["state"], C.C_SEIZE), I.head(cur[3])["opp"]], [1, "B"], "after pick, load %d: once, B next" % i)
	# 接口关：直交后存读，结清不重抽
	var e := D.deliver(p.s, T89.all31(), _offer(D.fresh(), "Z", I.P_BAG), I.fresh(), off(), I.P_BAG, p.ctx())
	var k := Mod106Run.round_trip(e["state"], T89.all31(), Mod31Ledger.fresh_rec(), e["inbox"], off(), e["src"])
	var k2 := Mod106Run.round_trip(k[0], k[1], k[2], k[3], k[4], k[5])
	t.eq([(k2[4] as Mod89Config).on(), int(k2[0]["ups_opened"]), D.find(k2[5], _id("Z"))["via"]], [false, int(e["state"]["ups_opened"]), D.VIA_DIRECT], "off kept, direct kept")
	var z := D.pick_direct(k2[0], k2[1], k2[5], _id("Z"), C.C_SEE, "rz", p.ctx())
	t.eq([z["ok"], C.copies(z["state"], C.C_SEE)], [true, C.copies(e["state"], C.C_SEE) + 1], "direct pick after loads: once")
	var old := Mod106Run.restore(JSON.parse_string(JSON.stringify(Mod89Run.save(p.s, T89.all31(), Mod31Ledger.fresh_rec(), I.fresh(), T89.on()))))
	t.eq(old[5], D.fresh(), "old save: empty source table")
	var bad: Dictionary = JSON.parse_string(JSON.stringify(Mod89Run.save(p.s, T89.all31(), Mod31Ledger.fresh_rec(), I.fresh(), T89.on())))
	bad["mod106"] = {"rows": 4}
	t.eq(Mod106Run.restore(bad)[5], D.fresh(), "bad table: empty")
