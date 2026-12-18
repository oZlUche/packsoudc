## MOD-78 03S4 卸货单独开关（[Mod78Config] [Mod78Unload] [Mod78Run]），全部在 L2-10 原规则与原演练上真打：
## 开着与原 a2_unload / a2_unload_fight / a2_edges / a2_both 逐字一致；关着与原「没选」逐字一致，照常开战；
## 开场额外格挡 2，4 秒整消失，03P4 仍按 6 秒；格数、负重、战后携带不变；换件、卸下、同名捡回、换趟、禁用、坏值各自核实；存读两轮。
extends RefCounted

const R := preload("res://core/run/faith/p07_brutus_load.gd")
const M := preload("res://core/run/faith/p07_brutus_load_maps.gd")
const F := preload("res://core/run/faith/p07_brutus_load_fight.gd")
const E := preload("res://core/run/faith/p07_brutus_load_effect.gd")
const P := preload("res://core/run/faith/p07_brutus_load_practice.gd")
const U := preload("res://core/run/mod_78/mod78_unload.gd")

const SCENES := ["a2_unload", "a2_unload_fight", "a2_edges", "a2_both"]


static func blocks(out: Dictionary) -> Array:
	var rows: Array = []
	for h in out["taken"]:
		rows.append([snappedf(StatMath.to_float(int(h["t"])), 0.01), StatMath.to_float(int(h["block"]))])
	return rows


static func _strip(out: Dictionary) -> String:
	var d := out.duplicate(true)
	d.erase("m78")
	return JSON.stringify(d)


static func on() -> Mod78Config:
	return Mod78Config.from({})


static func off() -> Mod78Config:
	return Mod78Config.from({"guard.unload": false})


static func run_config(t: TestCase) -> void:
	t.begin("MOD-78 · 配置：未写 = 原版开；false 关；非布尔只停本项；服务不在 = absent；未知键留")
	t.check(Mod78Keys.present(), "L2-10 原规则与演练在")
	var c := on()
	t.eq([c.on(Mod78Keys.UNLOAD), c.why(Mod78Keys.UNLOAD), c.sources[Mod78Keys.UNLOAD]], [true, "", "default"], "默认开")
	c = off()
	t.eq([c.on(Mod78Keys.UNLOAD), c.why(Mod78Keys.UNLOAD)], [false, "disabled"], "false 关")
	c = Mod78Config.from({"guard.unload": "yes", "zz": 1})
	t.eq([c.on(Mod78Keys.UNLOAD), c.why(Mod78Keys.UNLOAD), c.sources[Mod78Keys.UNLOAD], c.unknown], [false, "invalid", "invalid", {"zz": 1}], "坏值只停本项，未知键留")
	c = Mod78Config.from({}, false)
	t.eq([c.on(Mod78Keys.UNLOAD), c.why(Mod78Keys.UNLOAD)], [false, "absent"], "服务不在")
	t.eq(Mod78Keys.card_of(Mod78Keys.UNLOAD), "03S4", "键对 03S4")


static func run_scene_parity(t: TestCase) -> void:
	t.begin("MOD-78 A2 · 四个原场景：开着与原版逐字一致；关着与原版「没选」（s4 为空）逐字一致")
	for s in SCENES:
		t.eq(_strip(U.play(s, on())), JSON.stringify(F.play(s)), "%s 开着 = 原版" % s)
		t.eq(_strip(U.play(s, off())), JSON.stringify(F.play(s, {"s4": ""})), "%s 关着 = 原版没选" % s)
		t.eq(_strip(U.play(s, Mod78Config.from({"guard.unload": 0}))), JSON.stringify(F.play(s, {"s4": ""})), "%s 坏值 = 关" % s)
	t.eq(U.play("a2_unload_fight", on())["m78"]["skip"], R.U_FIGHT, "塔盾是战斗件：原规则不认，记 fight")
	t.eq(U.play("a2_unload", off())["m78"]["skip"], "disabled", "关着记 disabled")


static func run_numbers(t: TestCase) -> void:
	t.begin("MOD-78 A2 · 开场额外格挡 2、4 秒整消失；03P4 仍按 6 秒；格数、负重不变")
	var a := U.play("a2_unload", on())
	var b := U.play("a2_unload", off())
	t.eq(blocks(a).slice(0, 3), [[1.5, 7.0], [3.15, 7.0], [4.8, 5.0]], "开：4 秒前 7（塔盾 5 + 2）")
	t.eq(blocks(b).slice(0, 3), [[1.5, 5.0], [3.15, 5.0], [4.8, 5.0]], "关：只剩塔盾 5")
	t.eq(F.through(b) - F.through(a), StatMath.from_float(4.0), "两下各少 2")
	t.eq(int(F.line(a, E.A_OPEN)["s4"]), 2, "开场那一行写 +2")
	t.eq([a["plan"]["weight"], a["pieces"]], [b["plan"]["weight"], b["pieces"]], "负重、上场的件一样")
	var e := U.play("a2_edges", on())
	var e0 := U.play("a2_edges", off())
	t.eq(blocks(e), [[2.0, 10.0], [4.0, 8.0], [6.0, 5.0]], "开：4.0 秒整 +2 已无，6.0 秒整 +3 已无")
	t.eq(blocks(e0), [[2.0, 8.0], [4.0, 8.0], [6.0, 5.0]], "关：03P4 照 6 秒边界，只少 +2")
	var bo := U.play("a2_both", on())
	var bo0 := U.play("a2_both", off())
	t.eq([blocks(bo), blocks(bo0)], [[[2.0, 10.0], [4.2, 8.0], [6.4, 5.0]], [[2.0, 8.0], [4.2, 8.0], [6.4, 5.0]]], "两张牌：关卸货只去 2 秒那下的 +2")
	t.eq([bo["plan"]["p4_block"], bo0["plan"]["p4_block"], bo["plan"]["s4_block"], bo0["plan"]["s4_block"]], [3, 3, 2, 0], "03P4 不受影响")


static func _p(cards: Array = ["03S4"]) -> P07BrutusLoadPractice:
	return P.open(cards)


static func run_choose(t: TestCase) -> void:
	t.begin("MOD-78 · 选定：原 unload_why 判，只读拒绝；开着也不补牌；关着不收")
	var p := _p()
	var st := U.new_state()
	var got := U.choose(p, on(), st, "steel")
	t.eq([got["ok"], got["bind"]["key"], got["bind"]["id"], got["bind"]["trip"]], [true, "steel", "steel_ingot", "c1"], "钢锭：按趟、货键、物品 id 绑定")
	var before := JSON.stringify(st)
	t.eq(U.choose(p, on(), st, "tower")["why"], R.U_FIGHT, "塔盾：fight")
	t.eq(U.choose(p, on(), U.new_state(), "cabbage")["why"], R.U_SMALL if int(M.good("cabbage")["cells"]) < 2 else R.W_OK, "白菜：按原格数")
	t.eq(U.choose(p, on(), st, "nothing")["why"], U.UNKNOWN, "不是原演练的货")
	t.eq(U.choose(p, off(), st, "ore")["why"], "disabled", "关着不收")
	t.eq(JSON.stringify(st), before, "拒绝什么也不写")
	t.eq(U.choose(_p([]), on(), U.new_state(), "steel")["why"], R.W_NOT_HELD, "没持 03S4：not_held（开着不补牌）")


static func run_fight(t: TestCase) -> void:
	t.begin("MOD-78 · 开打复核：通过才卸；换件、卸下、同名捡回、换趟、禁用都只跳过卸货，照常开战；战后携带不变")
	var p := _p()
	var st := U.new_state()
	U.choose(p, on(), st, "steel")
	var keep: Array = p.carried().duplicate()
	var w := p.weight()
	var a := U.fight(p, on(), st, "a2_unload")
	var none := U.fight(p, on(), U.new_state(), "a2_unload")
	t.eq([a["m78"]["s4"], a["m78"]["skip"], none["m78"]["skip"]], ["steel", "", U.NO_PICK], "绑定通过：卸钢锭；没选：no_pick")
	t.eq(F.through(none) - F.through(a), StatMath.from_float(4.0), "开场两下各少 2")
	t.eq(_strip(a), JSON.stringify(F.play("a2_unload", {"carried": keep, "held": ["03S4"], "s4": "steel", "layers": 0, "cap": p.cap()})), "与原 play 逐字一致")
	t.eq([p.carried(), p.weight(), a["plan"]["weight"]], [keep, w, w], "战后携带、负重不变；这一场照样算重")
	var dis := U.fight(p, off(), st, "a2_unload")
	t.eq([dis["m78"]["skip"], _strip(dis)], ["disabled", _strip(none)], "关着：只跳过卸货，与没选一样开战")
	t.eq(U.fight(p, Mod78Config.from({"guard.unload": "x"}), st, "a2_unload")["m78"]["skip"], "invalid", "坏值：跳过")
	U.choose(p, on(), st, "ore")
	t.eq(U.check(p, on(), st)["s4"], "ore", "换件：重新选才换绑")
	p.drop("ore")
	var dropped := U.fight(p, on(), st, "a2_unload")
	t.eq([dropped["m78"]["skip"], dropped["guards"], int(dropped["end"]) > 0], [U.LAYOUT, [], true], "卸下：layout，照常开战")
	p.pick("ore")
	t.eq(U.check(p, on(), st)["why"], U.LAYOUT, "同名货捡回：算新布局，不自动换绑")
	U.choose(p, on(), st, "ore")
	p.drop("log")
	t.eq(U.check(p, on(), st)["why"], U.LAYOUT, "改了别的货：布局版本变了，同样失效")
	U.choose(p, on(), st, "ore")
	p.next_chapter()
	t.eq(U.check(p, on(), st)["why"], U.TRIP, "换趟：trip")
	U.clear(st)
	t.eq(U.check(p, on(), st)["why"], U.NO_PICK, "取消：no_pick")


static func run_rule_recheck(t: TestCase) -> void:
	t.begin("MOD-78 · 原规则复核：绑定未变但持牌被 MOD-20 拿掉时原 plan_of 不认，只跳过；03P4 照常")
	var p := _p(["03P4", "03S4"])
	var st := U.new_state()
	U.choose(p, on(), st, "steel")
	var full := U.start(p, on(), st)
	t.eq([full["s4_block"], full["p4_block"] > 0, full["m78"]["skip"]], [2, true, ""], "两张牌都在")
	var m20 := Mod20Config.from({"guard.ballast": false})
	var no_p4 := U.start(p, on(), st, {"m20": m20})
	t.eq([no_p4["s4_block"], no_p4["p4_block"]], [2, 0], "MOD-20 关大件格挡：卸货不受影响")
	var e := U.fight(p, on(), st, "a2_edges")
	var e0 := U.fight(p, off(), st, "a2_edges")
	var gap: Array = []
	for i in mini(blocks(e).size(), blocks(e0).size()):
		gap.append([blocks(e)[i][0], blocks(e)[i][1] - blocks(e0)[i][1]])
	t.eq(gap, [[2.0, 2.0], [4.2, 0.0], [6.4, 0.0]], "全部货（大锤拖慢敌人）：4 秒前那下多 2，之后一样")
	t.eq(int(F.line(e0, E.A_OPEN)["p4"]), int(F.line(e, E.A_OPEN)["p4"]), "03P4 两边一样")
	var locked := U.start(p, on(), st)
	U.clear(st)
	t.eq(locked["s4_block"], 2, "锁定的一场：之后取消不改这一份")


static func run_save(t: TestCase) -> void:
	t.begin("MOD-78 · 存读两轮：开关、绑定、复核与真打原样；旧档 missing 且没有绑定")
	var p := _p()
	var st := U.new_state()
	var cfg := Mod78Config.from({"guard.unload": true, "zz": 3})
	U.choose(p, cfg, st, "hide")
	var want := U.fight(p, cfg, st, "a2_both")
	var cur := p
	var c := cfg
	var s := st
	for i in 2:
		var got := Mod78Run.restore(JSON.parse_string(JSON.stringify(Mod78Run.save(cur, c, s))))
		cur = got[0]
		c = got[1]
		s = got[2]
		t.eq([U.check(cur, c, s), int(c.unknown["zz"]), c.sources[Mod78Keys.UNLOAD]], [U.check(p, cfg, st), 3, "key"], "第 %d 轮：绑定仍通过" % (i + 1))
	t.eq(JSON.stringify(U.fight(cur, c, s, "a2_both")), JSON.stringify(want), "读回后真打逐字一致")
	var bad := Mod78Run.restore(JSON.parse_string(JSON.stringify(Mod78Run.save(p, Mod78Config.from({"guard.unload": "x"}), st))))
	t.eq([(bad[1] as Mod78Config).why(Mod78Keys.UNLOAD), U.check(bad[0], bad[1], bad[2])["s4"]], ["invalid", ""], "坏值读回仍停本项")
	var old := Mod78Run.restore(JSON.parse_string(JSON.stringify(p.to_dict())))
	t.eq([(old[1] as Mod78Config).on(Mod78Keys.UNLOAD), (old[1] as Mod78Config).sources[Mod78Keys.UNLOAD], U.check(old[0], old[1], old[2])["why"]],
		[true, "missing", U.NO_PICK], "旧档：原版开、missing、没有绑定证据 = 没选")
