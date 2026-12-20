## MOD-637：饱食与通用属性牌给的生命上限 —— 吃下、选牌、过步到期、下一战。
## 真实入口 = game.tscn 自由模式种子 9、「进攻」那套；食物放进背包是【构造】（board.try_add），吃是真的 FoodModule.eat，走步是真的 RunState.step_to；
## 通用牌是【直接置位】（lv.taken），暂停是【直接置位】（food.paused）。
extends RefCounted

const H := preload("res://core/run/mod_637/mod637_hp_sources.gd")
const P := preload("res://tools/mod_637_hp_probe.gd")


static func frame_scan(t: TestCase, root: Window) -> void:
	t.begin("MOD-637 数据扫描：吃得下且带生命上限的食物、改生命上限的局内 buff")
	var got := P.open(root)
	var flow: GameFlow = got[1]
	var s := H.scan(flow.items, flow.run.buff_defs)
	var fid: Array = (s["foods"] as Array).map(func(x): return x["id"])
	var bid: Array = (s["buffs"] as Array).map(func(x): return x["id"])
	t.check(fid.has("roast_meat_2") and fid.has("field_rations") and fid.has("meat_stew"), "食物命中含烤肉 / 行军口粮 / 肉汤（%s）" % str(fid))
	t.check(bid.has("card_hp_flat") and bid.has("card_hp_pct"), "通用牌命中体魄 / 强健（%s）" % str(bid))
	t.check(int(s["scanned"]["items"]) > 100, "扫描了 %d 件道具、%d 个局内 buff" % [int(s["scanned"]["items"]), int(s["scanned"]["run_buffs"])])
	P.close(got[0])


static func frame_paths(t: TestCase, root: Window) -> void:
	t.begin("MOD-637 无加成 / 单来源 / 叠加：编译可见值、来源、生命池、开场与战后")
	var got := P.open(root)
	var flow: GameFlow = got[1]
	var run := flow.run
	var b0 := H.breakdown(run)
	var c0 := H.compiled(run)
	t.check(c0["max_hp"] == H.expected(b0, 0.0) and c0["pool"] == c0["max_hp"], "无加成：编译 %d = 期望 = 开场池" % c0["max_hp"])
	P.give_card(run, &"card_hp_flat")
	var b1 := H.breakdown(run)
	var c1 := H.compiled(run)
	t.check(float(b1["card_flat"]) == 10.0 and c1["max_hp"] == c0["max_hp"] + 10, "体魄：编译 +10（%d）" % c1["max_hp"])
	t.check(c1["pool"] == c1["max_hp"] and int(c1["flat_raw"]) == 0, "牌折进基值：编译基线无加算修饰，开场池 = 编译（不重复）")
	P.give_card(run, &"card_hp_pct")
	var b2 := H.breakdown(run)
	var c2 := H.compiled(run)
	t.check(c2["max_hp"] == H.expected(b2, 0.0) and c2["pool"] == c2["max_hp"], "体魄 + 强健：编译 %d = 期望 %d = 开场池" % [c2["max_hp"], H.expected(b2, 0.0)])
	var ate := P.eat(run, &"roast_meat_2")
	t.check(not ate.is_empty(), "真吃烤肉（中）：%s" % str(ate))
	var b3 := H.breakdown(run)
	var c3 := H.compiled(run)
	t.check(float(b3["food_hp"]) == 50.0 and c3["max_hp"] == c2["max_hp"] + 50, "叠加烤肉：编译 +50（%d）" % c3["max_hp"])
	t.check(StatMath.to_int(int(c3["flat_raw"])) == 50 and c3["pool"] == c3["max_hp"] + 50, "食物走基线加算：开场池 %d = 编译 + 50（MOD-628 已知重复）" % c3["pool"])
	var f := H.fight(c3["spec"], P.foe(run), 9)
	t.check(int(f["initial"][1]) == c3["pool"], "真打开场上限 = 生命池（%s）" % str(f["initial"]))
	P.close(got[0])


static func frame_expiry(t: TestCase, root: Window) -> void:
	t.begin("MOD-637 临界过期、暂停再开、多次预览")
	var got := P.open(root)
	var flow: GameFlow = got[1]
	var run := flow.run
	var c0 := H.compiled(run)
	P.eat(run, &"field_rations")
	var food := FoodModule.of(run)
	food.entries[0]["left"] = 1     # 【直接置位】只剩 1 步
	var c1 := H.compiled(run)
	for _i in 3:
		H.compiled(run, true)
	t.check(int(food.entries[0]["left"]) == 1 and H.compiled(run)["max_hp"] == c1["max_hp"], "预览编译 3 次：剩 1 步不变、可见值不变（%d）" % c1["max_hp"])
	t.check(c1["max_hp"] == c0["max_hp"] + 20, "口粮 +20（%d）" % c1["max_hp"])
	food.paused = true     # 【直接置位】暂停
	var cp := H.compiled(run)
	t.check(cp["max_hp"] == c0["max_hp"] and not food.entries.is_empty(), "暂停：编译不带食物、份子还在（%d）" % cp["max_hp"])
	var moved_paused := P.step(run)
	t.check(moved_paused and int(food.entries[0]["left"]) == 1, "暂停时走一步不扣步数")
	food.paused = false
	t.check(H.compiled(run)["max_hp"] == c1["max_hp"], "再开：回到 +20")
	var moved := P.step(run)
	t.check(moved and food.entries.is_empty(), "只剩 1 步时走一步：到期移除")
	var c2 := H.compiled(run)
	t.check(c2["max_hp"] == c0["max_hp"] and c2["pool"] == c0["pool"], "到期后下一战：编译 / 开场池回到无加成（%d / %d）" % [c2["max_hp"], c2["pool"]])
	P.close(got[0])


static func run_switch(t: TestCase) -> void:
	t.begin("MOD-637 开关")
	t.check(H.on({}) and not H.on({"run.hp_source_trace": false}), "默认开，写 false 才关")
