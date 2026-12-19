## MOD-47 行动选单到共享次数结算（[Mod47Config] [Mod47Turn] [Mod47Run]），全部在一份 L2-14 共享账本上走。
## 本支不含 MOD-30：只核选单与提交不在时只拒不写、升级与休息照常；配套副本（#1856 a7f159cd4 的 core/run/mod_30/ 与
## p07_action_choice*）在时跑全部：3/3 分路（未偷免费逃不扣、偷袭扣 1、偷中选物整理再溜走 3 → 2 → 1、偷失扣 1 强制迎战）；
## 关偷取允许已付选物收尾、关逃跑仍能开战、单关不改别的行与已偷事实、总开关关走旧版（退回不进账本）；
## 首次实付后的下一次普通升级才有留一手；休息补次开 / 关 / 满额 / 取消 / 同号；旧价换敌、零次、写入失败、两次读回后重试。
extends RefCounted

const L := preload("res://core/run/faith/p07_action_ledger.gd")

const CTX := {"kind": "battle", "cards": []}


static func _cfg(off: Array = []) -> Mod47Config:
	return Mod47Config.without(off)


static func _start(foe: String = "foe1") -> Dictionary:
	var s := L.fresh("run1")
	return L.enter(s, foe)["state"]


static func _absent(t: TestCase) -> bool:
	if Mod47Keys.present30():
		return false
	t.eq(Mod47Turn.view(_start(), _cfg(), CTX)["why"], Mod47Keys.WHY_ABSENT, "MOD-30 不在：选单拒，本项在配套副本跑")
	return true


## 显示 → 提交一个行动：{r（submit 的结果）, s（新账本）, rec}
static func _go(s: Dictionary, cfg: Mod47Config, rec: Dictionary, act: String, req: String, input: String = "", ctx: Dictionary = CTX) -> Dictionary:
	var it := Mod47Turn.intent(s, cfg, ctx, act)
	var r := Mod47Turn.submit(s, cfg, rec, ctx, it, {"req": req, "input": input, "item": "coin" if input == L.IN_HIT else "", "cells": 1})
	return {"r": r, "s": r["state"], "rec": r["rec"], "it": it}


static func _ids(s: Dictionary, cfg: Mod47Config, ctx: Dictionary = CTX) -> Array:
	return Mod47Turn.ids(s, cfg, ctx)


static func _rows(s: Dictionary, cfg: Mod47Config, ctx: Dictionary = CTX) -> Array:
	var out: Array = []
	for r in Mod47Turn.view(s, cfg, ctx)["rows"]:
		out.append([String(r["id"]), String(r["why"]), int(r["cost"]), int(r["pct"])])
	return out


static func run_absent(t: TestCase) -> void:
	t.begin("MOD-47 · MOD-30 不在：选单与提交都拒，账本一笔不写；升级、选牌、休息照 MOD-31")
	if Mod47Keys.present30():
		t.check(_cfg().ready30(), "配套副本：MOD-30 在，本项只在不含 MOD-30 的分支上核")
		return
	var cfg := _cfg()
	var s := _start()
	var before := L.to_text(s)
	t.eq(Mod47Turn.view(s, cfg, CTX)["why"], Mod47Keys.WHY_ABSENT, "选单拒")
	t.eq(Mod47Turn.intent(s, cfg, CTX, "steal"), {}, "不发凭据")
	var r := Mod47Turn.submit(s, cfg, Mod47Turn.fresh_rec(), CTX, {"id": "steal", "enc": 1, "ver": int(s["ver"])}, {"req": "q1", "input": "hit"})
	t.eq(r["why"], Mod47Keys.WHY_ABSENT, "提交拒")
	t.eq(L.to_text(r["state"]), before, "账本一笔不写")
	t.eq(cfg.reason(Mod47Keys.STEAL), "absent", "行动键 absent")
	var s2 := L.fresh("run1")
	s2["left"] = 2     # 构造：用掉一次
	t.eq(int(Mod47Turn.rest(s2, cfg, Mod47Turn.fresh_rec(), "r1")["state"]["left"]), 3, "休息补次照 MOD-31")


static func run_config(t: TestCase) -> void:
	t.begin("MOD-47 · 配置：一份表拆两边；缺键 = 开；false 关；坏值只停本项；未知键留着不启用；两次读回")
	var c := _cfg()
	for key in Mod47Keys.ORDER:
		if Mod47Keys.of30(key) and not c.ready30():
			continue
		t.check(c.on(key), "默认开：%s" % key)
	var d := Mod47Config.from({"rest.refill": "no", "card.keep": false, "action.steal": 2, "zz.future": true})
	t.check(not d.on(Mod31Keys.REST), "休息坏值只停本项")
	t.eq(d.reason(Mod31Keys.REST), "invalid", "原因 invalid")
	t.check(not d.on(Mod31Keys.KEEP), "显式关")
	t.check(d.on(Mod31Keys.SEIZE), "其它牌不受连累")
	t.eq(d.unknown.get("zz.future"), true, "未知键原样留")
	if d.ready30():
		t.check(not d.on(Mod47Keys.STEAL), "行动坏值只停本项")
		t.eq(d.reason(Mod47Keys.STEAL), "invalid", "原因 invalid")
		t.check(d.on(Mod47Keys.ESCAPE), "其它行动不受连累")
	var once := Mod47Run.round_trip(_start(), d, Mod47Turn.fresh_rec())
	var twice := Mod47Run.round_trip(once[0], once[1], once[2])
	t.eq(JSON.stringify((twice[1] as Mod47Config).table()), JSON.stringify(d.table()), "两次读回开关与原因不变")
	var old := Mod47Run.restore({"ledger": L.to_text(_start())})
	t.eq(JSON.stringify((old[1] as Mod47Config).table()), JSON.stringify(_cfg().table()), "旧档没有 mod47 = 原版全开")


## 不在期间写出的存档（与 MOD-30 在不在无关，按不在时版本的格式手写）：行动设置在 mod30.keys，未知字段另放
static func _absent_doc(key: StringName, v: Variant, has: bool) -> Dictionary:
	var keys := {}
	if has:
		keys[String(key)] = v
	return {"ledger": L.to_text(_start()), "mod47": {"cfg": {"version": Mod47Keys.VERSION, "mod30": {"keys": keys},
		"mod31": Mod31Config.from({"rest.refill": false}).to_dict(), "unknown": {"zz.future": {"a": {"b": 1}}}},
		"rests_off": ["r1"], "outside": {}}}


## 原输入在 MOD-30 在场时应有的开关与原因
static func _want(_key: StringName, v: Variant, has: bool) -> Array:
	if not has:
		return [true, ""]
	if v is bool:
		return [v, "" if v else "disabled"]
	return [false, "invalid"]


static func run_absent_keeps(t: TestCase) -> void:
	t.begin("MOD-47 · 不在期间行动设置原样留：四键 × 显式关 / 坏值 / 缺键，两轮存读不进 unknown；旧档误放的键迁回；MOD-30 在时按原键解析")
	var inputs := [["false", false, true], ["str", "false", true], ["none", null, false]]
	for key in Mod47Keys.ACT_KEYS:
		for row in inputs:
			var tag := "%s/%s" % [key, row[0]]
			var raw := {"rest.refill": false, "zz.future": {"a": {"b": 1}}}
			if row[2]:
				raw[String(key)] = row[1]
			var cfg := Mod47Config.from(raw)
			var s := _start()
			var rec := Mod47Turn.fresh_rec()
			rec["rests_off"] = ["r1"]
			var back := Mod47Run.round_trip(s, cfg, rec)
			back = Mod47Run.round_trip(back[0], back[1], back[2])
			var c2: Mod47Config = back[1]
			t.eq(c2.unknown, {"zz.future": {"a": {"b": 1}}}, tag + "：未知字段原样，不混行动键")
			t.eq([L.to_text(back[0]), back[2]["rests_off"]], [L.to_text(s), ["r1"]], tag + "：账本与休息号原样")
			t.check(not c2.on(Mod31Keys.REST), tag + "：休息开关照原（关）")
			var w := _want(key, row[1], row[2])
			if c2.ready30():
				t.eq([c2.on(key), c2.reason(key)], w, tag + "：MOD-30 在：按原键")
			else:
				var k30: Dictionary = c2.to_dict()["mod30"].get("keys", {})
				t.eq([k30.has(String(key)), k30.get(String(key))], [row[2], row[1]], tag + "：不在：原值原样留")
				t.eq(c2.reason(key), "absent", tag + "：不在只影响可用性")
				var r := Mod47Turn.submit(back[0], c2, back[2], CTX, {"id": "steal", "enc": 1, "ver": int(back[0]["ver"])}, {"req": "q9", "input": "hit"})
				t.eq([r["why"], L.to_text(r["state"])], [Mod47Keys.WHY_ABSENT, L.to_text(s)], tag + "：不在时提交拒，不扣次")
			# 不在时版本写出的档，在当前版本读回（配套副本 = 恢复）
			var restored := Mod47Run.restore(JSON.parse_string(JSON.stringify(_absent_doc(key, row[1], row[2]))))
			var c3: Mod47Config = restored[1]
			t.eq(c3.unknown, {"zz.future": {"a": {"b": 1}}}, tag + "：不在时的档读回：未知字段原样")
			if c3.ready30():
				t.eq([c3.on(key), c3.reason(key)], w, tag + "：不在时的档恢复：按原键重新解析")
				t.eq(JSON.stringify(c3.table()), JSON.stringify(Mod47Config.from(raw).table()), tag + "：与同输入直接构造一致")
	var legacy := {"version": Mod47Keys.VERSION, "mod30": {}, "mod31": Mod31Config.from({}).to_dict(),
		"unknown": {"action.steal": false, "action.feint": "x", "zz.future": 1}}
	var lc := Mod47Config.from_dict(JSON.parse_string(JSON.stringify(legacy)))
	t.eq(lc.unknown, {"zz.future": 1.0}, "旧档：误放进 unknown 的行动键迁出")
	if lc.ready30():
		t.eq([lc.on(Mod47Keys.STEAL), lc.reason(Mod47Keys.FEINT), lc.on(Mod47Keys.ESCAPE)], [false, "invalid", true], "旧档：按原键解析")
	else:
		t.eq(lc.to_dict()["mod30"], {"keys": {"action.steal": false, "action.feint": "x"}}, "旧档 MOD-30 不在：迁进行动设置留着")


static func run_route(t: TestCase) -> void:
	t.begin("MOD-47 A2 · 3/3 分路：未偷免费逃不扣；偷袭扣 1；偷中选物整理再溜走 3 → 2 → 1；偷失扣 1 并强制迎战")
	if _absent(t):
		return
	var cfg := _cfg()
	var rec := Mod47Turn.fresh_rec()
	var s := _start()
	t.eq(_ids(s, cfg), ["free", "fight", "ambush", "steal"], "到点：可选 免费逃 / 开战 / 偷袭 / 偷取")
	var a := _go(s, cfg, rec, "free", "q1")
	t.eq([a["r"]["why"], a["r"]["res"]["outcome"], int(a["s"]["left"])], ["", "stay", 3], "未偷免费逃：留在原点，不扣（3/3）")
	var b := _go(_start(), cfg, rec, "ambush", "q2")
	t.eq([b["r"]["res"]["outcome"], int(b["s"]["left"]), int(b["r"]["res"]["cost"])], ["battle", 2, 1], "偷袭：扣 1 开战")
	var c := _go(_start(), cfg, rec, "steal", "q3", L.IN_HIT)
	t.eq([c["r"]["res"]["outcome"], int(c["s"]["left"])], ["pick", 2], "偷中：扣 1（3 → 2），去选物")
	t.eq(_ids(c["s"], cfg), [], "选物中：页上什么都不能选")
	var sc: Dictionary = Mod47Turn.took(c["s"])["state"]
	sc = Mod47Turn.tidied(sc)["state"]
	t.eq(_ids(sc, cfg), ["slip", "fight", "steal"], "整理回页：溜走 / 开战 / 再偷（免费逃与偷袭因已偷关）")
	var d := _go(sc, cfg, rec, "slip", "q4")
	t.eq([d["r"]["res"]["outcome"], int(d["s"]["left"]), int(d["s"]["cap"])], ["stay", 1, 3], "溜走：再扣 1（2 → 1），留在原点")
	t.eq(int(L.enc(d["s"])["stolen"]), 1, "已偷事实保留")
	var e := _go(_start(), cfg, rec, "steal", "q5", L.IN_MISS)
	t.eq([e["r"]["res"]["outcome"], int(e["s"]["left"]), L.stage(e["s"])], ["forced", 2, "forced"], "偷失：扣 1，强制迎战")
	t.eq(_ids(e["s"], cfg), ["fight"], "失手后只能开战")
	var f := _go(e["s"], cfg, rec, "fight", "q6")
	t.eq([f["r"]["res"]["outcome"], int(f["s"]["left"])], ["battle", 2], "开战不扣")


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-47 A1 · 关偷取仍可收尾已付选物；关逃跑仍可开战；单关不改别的行与已偷事实；预览后关项拒；总开关关走旧版")
	if _absent(t):
		return
	var on := _cfg()
	var rec := Mod47Turn.fresh_rec()
	var c := _go(_start(), on, rec, "steal", "q1", L.IN_HIT)
	var nosteal := _cfg([Mod47Keys.STEAL])
	var sc: Dictionary = Mod47Turn.took(c["s"])["state"]
	sc = Mod47Turn.tidied(sc)["state"]
	t.eq(L.stage(sc), "back", "关偷取：已付的选物与整理照收尾")
	t.eq(_ids(sc, nosteal), ["slip", "fight"], "回页：偷取不列，其它照旧")
	t.eq(int(L.enc(sc)["stolen"]), 1, "已偷事实不动")
	var all := _rows(sc, on)
	var less: Array = []
	for r in all:
		if String(r[0]) != "steal":
			less.append(r)
	t.eq(_rows(sc, nosteal), less, "别的行、原因、费用、概率一字不动")
	var noesc := _cfg([Mod47Keys.ESCAPE])
	var s := _start()
	t.eq(_ids(s, noesc), ["fight", "ambush", "steal"], "关逃跑：免费逃不列")
	var f := _go(s, noesc, rec, "fight", "q2")
	t.eq([f["r"]["why"], f["r"]["res"]["outcome"]], ["", "battle"], "仍能正常开战")
	# 预览后关项
	var it := Mod47Turn.intent(s, on, CTX, "ambush")
	var r := Mod47Turn.submit(s, _cfg([Mod47Keys.AMBUSH]), rec, CTX, it, {"req": "q3"})
	t.eq(r["why"], "disabled", "显示后关偷袭：拒（关闭原因），不改选别的")
	t.eq(L.to_text(r["state"]), L.to_text(s), "不扣、不写")
	# 总开关关：旧版
	var old := {"on": false, "kind": "battle", "cards": []}
	t.eq(_ids(s, on, old), ["retreat", "fight", "ambush"], "总开关关：退回 / 开战 / 偷袭（旧版）")
	var back := _go(s, on, rec, "retreat", "q4", "", old)
	t.eq([back["r"]["ok"], back["r"]["res"]["ledger"], back["r"]["res"]["outcome"]], [true, false, "step"], "退回：不进账本")
	t.eq(L.to_text(back["s"]), L.to_text(s), "账本不动")
	t.check((back["rec"]["outside"] as Dictionary).has("q4"), "本层记下这次返回")
	var again := Mod47Turn.submit(s, on, back["rec"], old, back["it"], {"req": "q4"})
	t.check(bool(again["res"]["replay"]), "同号重发回第一次")
	var amb := _go(s, on, rec, "ambush", "q5", "", old)
	t.eq([amb["r"]["res"]["outcome"], int(amb["s"]["left"])], ["battle", 2], "旧版偷袭照账本扣 1")


static func run_keep(t: TestCase) -> void:
	t.begin("MOD-47 A2 · 首次实付后的下一次普通升级才有留一手；免费动作不算实付")
	if _absent(t):
		return
	var cfg := _cfg()
	var rec := Mod47Turn.fresh_rec()
	var s := _start()
	var u1 := Mod47Turn.open_up(s, cfg, "up1")
	t.check(not (u1["res"]["offer"] as Array).has("keep"), "没实付前开的升级：没有留一手")
	var a := _go(u1["state"], cfg, rec, "free", "q1")
	t.eq(int(a["s"]["first_spend_up"]), -1, "免费逃不算实付")
	var s2: Dictionary = L.walk_off(a["s"])["state"]
	s2 = L.enter(s2, "foe2")["state"]
	var b := _go(s2, cfg, rec, "ambush", "q2")
	t.eq(int(b["s"]["first_spend_up"]), 1, "偷袭是首次实付（此前开过 1 次升级）")
	var u2 := Mod47Turn.open_up(b["s"], cfg, "up2")
	t.check((u2["res"]["offer"] as Array).has("keep"), "下一次普通升级：有留一手")
	var p := Mod47Turn.pick(u2["state"], cfg, "up2", "keep", "pk1")
	t.eq([int(p["state"]["left"]), int(p["state"]["cap"])], [3, 4], "选留一手：2/3 → 3/4")
	var again := Mod47Turn.pick(p["state"], cfg, "up2", "keep", "pk1")
	t.eq([bool(again["res"]["replay"]), int(again["state"]["cap"])], [true, 4], "同号重发不再加")
	var u3 := Mod47Turn.open_up(b["s"], _cfg([Mod31Keys.KEEP]), "up2")
	t.check(not (u3["res"]["offer"] as Array).has("keep"), "关留一手：供选拿掉")


static func run_rest(t: TestCase) -> void:
	t.begin("MOD-47 A2 · 接 Mod31Ledger.rest：补次开、关、满额、取消、同号重发")
	if _absent(t):
		return
	var cfg := _cfg()
	var rec := Mod47Turn.fresh_rec()
	var b := _go(_start(), cfg, rec, "ambush", "q1")
	var s: Dictionary = b["s"]
	var r1 := Mod47Turn.rest(s, cfg, rec, "rest1")
	t.eq([int(r1["state"]["left"]), int(r1["res"]["gained"])], [3, 1], "补次开：2 → 3")
	var r2 := Mod47Turn.rest(r1["state"], cfg, r1["rec"], "rest1")
	t.eq([r2["why"], int(r2["state"]["left"])], [L.X_REST_SEEN, 3], "同号重发：不再给")
	var r3 := Mod47Turn.rest(r1["state"], cfg, r1["rec"], "rest2")
	t.eq([int(r3["res"]["gained"]), int(r3["state"]["left"])], [0, 3], "满额：给 0，不存")
	var r4 := Mod47Turn.rest(s, cfg, rec, "rest3", true)
	t.eq([r4["why"], int(r4["state"]["left"])], [L.X_CANCELLED, 2], "取消：不动")
	var off := _cfg([Mod31Keys.REST])
	var r5 := Mod47Turn.rest(s, off, rec, "rest4")
	t.eq([bool(r5["ok"]), int(r5["state"]["left"]), int(r5["res"]["gained"])], [true, 2, 0], "补次关：休息照常，不给回")
	var r6 := Mod47Turn.rest(r5["state"], cfg, r5["rec"], "rest4")
	t.eq([r6["why"], int(r6["state"]["left"])], [L.X_REST_SEEN, 2], "再开：同号不补发")
	var back := Mod47Run.round_trip(r5["state"], cfg, r5["rec"])
	back = Mod47Run.round_trip(back[0], back[1], back[2])
	t.eq(Mod47Turn.rest(back[0], back[1], back[2], "rest4")["why"], L.X_REST_SEEN, "两次读回后同号仍不补")


static func run_stale(t: TestCase) -> void:
	t.begin("MOD-47 A2 · 旧价换敌、零次、写入失败、同号重发、两次读回后重试：不多收、不补发、不吞可重试的请求")
	if _absent(t):
		return
	var cfg := _cfg()
	var rec := Mod47Turn.fresh_rec()
	var s := _start()
	var old_it := Mod47Turn.intent(s, cfg, CTX, "steal")
	var a := _go(s, cfg, rec, "free", "q1")
	var s2: Dictionary = L.walk_off(a["s"])["state"]
	s2 = L.enter(s2, "foe2")["state"]
	var r := Mod47Turn.submit(s2, cfg, rec, CTX, old_it, {"req": "q2", "input": L.IN_HIT})
	t.eq(r["why"], "stale", "旧价换敌：拒")
	t.eq(L.to_text(r["state"]), L.to_text(s2), "不扣、不写")
	var re := Mod47Turn.submit(s2, cfg, rec, CTX, Mod47Turn.intent(s2, cfg, CTX, "free"), {"req": "q1"})
	t.eq(re["why"], L.X_STALE, "上一遭遇的已结请求号到新遭遇：拒，不回放")
	# 零次
	var z := _start()
	z["left"] = 0     # 构造：三次已用完
	t.eq(_rows(z, cfg).filter(func(x: Array) -> bool: return x[0] == "steal")[0][1], "left", "零次：偷取灰（随机应变已用完）")
	var zr := Mod47Turn.submit(z, cfg, rec, CTX, {"id": "steal", "enemy": "foe1", "enc": 1, "stage": "arrive", "hands": 0,
		"cost": 1, "pct": 100, "ver": int(z["ver"]), "hand": 1}, {"req": "z1", "input": L.IN_HIT})
	t.eq([zr["why"], int(zr["state"]["left"])], ["left", 0], "零次硬交：拒，不扣成负")
	t.eq(_go(z, cfg, rec, "free", "z2")["r"]["why"], "", "零次仍可免费逃")
	# 写入失败 → 重试只扣一次
	var w := _start()
	var it := Mod47Turn.intent(w, cfg, CTX, "ambush")
	var w1 := Mod47Turn.submit(w, cfg, rec, CTX, it, {"req": "w1", "write_ok": false})
	t.eq([w1["why"], L.to_text(w1["state"])], [L.X_WRITE, L.to_text(w)], "写入失败：旧状态不动")
	var back := Mod47Run.round_trip(w1["state"], cfg, w1["rec"])
	back = Mod47Run.round_trip(back[0], back[1], back[2])
	var w2 := Mod47Turn.submit(back[0], back[1], back[2], CTX, it, {"req": "w1"})
	t.eq([w2["why"], int(w2["state"]["left"])], ["", 2], "两次读回后同号重试：成，只扣 1")
	var w3 := Mod47Turn.submit(w2["state"], cfg, w2["rec"], CTX, it, {"req": "w1"})
	t.eq([bool(w3["res"]["replay"]), int(w3["state"]["left"])], [true, 2], "再发同号：回第一次，不多收")
	var b2 := Mod47Run.round_trip(w2["state"], cfg, w2["rec"])
	b2 = Mod47Run.round_trip(b2[0], b2[1], b2[2])
	var w4 := Mod47Turn.submit(b2[0], b2[1], b2[2], CTX, it, {"req": "w1"})
	t.eq([bool(w4["res"]["replay"]), int(w4["state"]["left"])], [true, 2], "两次读回后再发：仍回第一次")
	var w5 := Mod47Turn.submit(w2["state"], cfg, w2["rec"], CTX, it, {"req": "w9"})
	t.eq(w5["why"], "stale", "新号拿旧凭据（页版本已变）：拒")
