## MOD-585：通用赠物牌在候选出现时有没有可发物品。真实游戏屏的流程层（标准出装、自由模式、自然之神），
## 资格对 LevelModule.eligible、可抽集合对 NatureGifts.pool、预测对实际 give；自然出现、替换候选、人为缺数据（副本）分列；
## 反复只读核对不改选牌抽签、赠物计数与存档
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const GAME := "res://ui/game/game.tscn"
const P := preload("res://core/run/mod_585/mod585_pool.gd")
const SOW := &"god_nature_sow"
const HERB := &"god_nature_herb_sense"
const FOOD := &"god_nature_food_sense"


static func _open(root: Window, prefix: String, sd: int, pantheon: bool = true) -> Array:
	var p := Support.paths(prefix)
	Support.cleanup(prefix)
	var game = load(GAME).instantiate()
	game.save_path = p["run"]
	game.meta_path = p["meta"]
	game.settings_path = p["settings"]
	root.add_child(game)
	Support.pass_tutorials(game.flow)
	game.flow.player_baseline = CombatantBaseline.with_hp(10000.0)
	return [game, Mod585Run.open(game.flow, sd, pantheon)]


static func _close(pair: Array, prefix: String) -> void:
	(pair[1] as Mod585Run).close()
	(pair[0] as Node).free()
	Support.cleanup(prefix)


static func run_config(t: TestCase) -> void:
	t.begin("MOD-585 开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.eq(Mod585Config.from({}).why(), "", "缺省开")
	t.eq(Mod585Config.from({"map.gift_pool_detail": false}).why(), "off", "关")
	t.eq(Mod585Config.from({"map.gift_pool_detail": "yes"}).why(), "invalid", "非布尔")
	var c := Mod585Config.from({"map.gift_pool_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod585Run.restore(JSON.parse_string(JSON.stringify(Mod585Run.save(c)))).why(), "off", "存读回")
	t.eq(Mod585Run.look(c, null), {"why": "off"}, "关了不核对")


static func run_dist(t: TestCase) -> void:
	t.begin("MOD-585 概率现算照 NatureGifts.roll：空池 / 总权重 0 兜底 / 档内平均 / 跳空档")
	var a := ItemDef.new()
	a.id = &"a"
	a.rarity = 0
	var b := ItemDef.new()
	b.id = &"b"
	b.rarity = 2
	var defs: Array[ItemDef] = [a, b]
	var none: Array[ItemDef] = []
	t.eq(P.verdict(P.dist(none, [1.0, 1.0, 1.0, 1.0, 1.0])), "空池", "没有东西")
	var z := P.dist(defs, [0.0, 0.0, 0.0, 0.0, 0.0])
	t.eq(P.verdict(z), "权重不足", "总权重 0")
	t.eq(float(z["p"]["a"]), 1.0, "兜底落最低一档")
	var only4 := P.dist(defs, [0.0, 0.0, 0.0, 0.0, 1.0])
	t.eq(float(only4["p"]["b"]), 1.0, "只有第 4 档有权重：往下落到 2")
	t.eq(P.verdict(only4), "可发（部分够不到）", "a 概率 0")
	var w := P.dist(defs, [50.0, 35.0, 10.0, 5.0, 0.0])
	t.check(absf(float(w["p"]["a"]) - 0.85) < 1e-6 and absf(float(w["p"]["b"]) - 0.15) < 1e-6, "第 1 档落到 0，第 3 档落到 2")
	var sk := P.dist(defs, [50.0, 35.0, 10.0, 5.0, 0.0], 0, true)
	t.check(absf(float(sk["p"]["a"]) - 50.0 / 60.0) < 1e-6, "skip：只在有东西的几档按比例分")


static func frame_pools(t: TestCase, root: Window) -> void:
	t.begin("MOD-585 种子 2 开局：万神院已到、选奉自然之神 → 三类赠物池逐件 = 宿主 pool、种子 3 件；对照（存档没开信仰、强设）→ 种子全锁、培育空池；资格逐条 = eligible")
	var pr := _open(root, "m585_pools", 2)
	var m: Mod585Run = pr[1]
	var run := m.run
	t.check(m.chose and m.faith_open and not m.forced, "真实入口：万神院选神成功、faith_open、begin 给的信仰")
	t.eq(run.selected_faith, &"nature", "开局奉自然之神")
	for kind in [&"herb", &"ingredient", &"seed", &"nature"]:
		var it := P.items(run, kind)
		t.check(bool(it["same"]), "%s：逐件筛选 = NatureGifts.pool（%d 件）多 %s 少 %s" % [kind, (it["host"] as Array).size(), it["extra"], it["missing"]])
	t.eq((P.items(run, &"seed")["ok"] as Array).size(), 3, "种子池 3 件")
	t.eq((P.items(run, &"herb")["ok"] as Array).size(), 2, "药材池 2 件")
	var a := P.audit(run)
	for cid in [SOW, HERB, FOOD]:
		t.eq(String(a[cid]["verdict"]), "可发", "%s：可发" % cid)
		t.check(String(a[cid]["next"]) != "", "%s：有下一件预测" % cid)
	for cid in a:
		t.check(bool(a[cid]["agree"]), "%s：逐条原因与 eligible 一致" % cid)
	t.check((a[&"god_nature_breed"]["why"] as Array).has("背包里没有 seed"), "育种：要背包里有种子")
	t.check(String(a[SOW]["text"]) != "", "培育有牌面文字")
	_close(pr, "m585_pools")
	var pc := _open(root, "m585_pools_c", 2, false)
	var mc: Mod585Run = pc[1]
	t.check(not mc.faith_open and mc.forced, "对照：存档没开信仰，开局后强设")
	var seeds := P.items(mc.run, &"seed")
	t.eq((seeds["ok"] as Array).size(), 0, "对照：种子池 0 件")
	t.check((seeds["out"] as Array).size() == 3 and (seeds["out"] as Array).all(func(e: Dictionary) -> bool: return String(e["why"]).begins_with("锁着")), "对照：三件都锁着（带信仰标签）")
	var ac := P.audit(mc.run)
	t.eq(String(ac[SOW]["verdict"]), "空池", "对照：培育空池")
	t.check(bool(ac[SOW]["eligible"]), "对照：培育照样有资格（资格不看赠物池）")
	_close(pc, "m585_pools_c")


static func _check_given(t: TestCase, r: Dictionary, tag: String) -> void:
	var g: Array = r["gifts"]
	t.eq(g.size(), 1, "%s：一次信号" % tag)
	if g.is_empty():
		return
	t.eq(String(g[0]["def"]), String(r["predict"]), "%s：给的 = 预测" % tag)
	t.eq(String(g[0]["at_end"]), "地上", "%s：落在地上" % tag)
	t.eq([int(r["ground"]), int(r["board"]), int(r["gift_n"]), int(r["draws"])], [1, 0, 1, 0], "%s：地面 +1、背包不变、计数 +1、不抽选牌签" % tag)


static func frame_natural(t: TestCase, root: Window) -> void:
	t.begin("MOD-585 自然出现：种子 2 真实开局培育、食材感知都给到地上、动物交谈正常未触发；对照种子 6 三次都给；强设对照培育空池不给但计数 +1")
	var pr := _open(root, "m585_nat2", 2)
	var m: Mod585Run = pr[1]
	var rs := m.natural(5)
	var by := {}
	for r in rs:
		by[String(r["card"])] = r
	t.check(by.has(String(SOW)) and by.has(String(FOOD)) and by.has("god_nature_talk"), "培育、食材感知、动物交谈都自然出现")
	if by.has(String(SOW)):
		_check_given(t, by[String(SOW)], "培育")
	if by.has(String(FOOD)):
		_check_given(t, by[String(FOOD)], "食材感知")
	if by.has("god_nature_talk"):
		t.eq(String(by["god_nature_talk"]["outcome"]), "正常未触发", "动物交谈：拿牌不给")
		t.eq(int(by["god_nature_talk"]["gift_n"]), 0, "动物交谈：计数不动")
	_close(pr, "m585_nat2")
	var pc := _open(root, "m585_nat6", 6)
	var mc: Mod585Run = pc[1]
	var given: Array = mc.natural(5).filter(func(r: Dictionary) -> bool: return String(r["class"]) == P.IMMEDIATE)
	t.eq(given.size(), 3, "对照种子 6：三张即时赠物牌")
	for r in given:
		_check_given(t, r, "种子 6 " + String(r["card"]))
	_close(pc, "m585_nat6")
	var pf := _open(root, "m585_nat2f", 2, false)
	var mf: Mod585Run = pf[1]
	var sow: Array = mf.natural(5).filter(func(r: Dictionary) -> bool: return String(r["card"]) == String(SOW))
	t.eq(sow.size(), 1, "强设对照：培育自然出现")
	if not sow.is_empty():
		t.eq(String(sow[0]["outcome"]), "空池未给", "强设对照：空池未给")
		t.eq([(sow[0]["gifts"] as Array).size(), int(sow[0]["ground"]), int(sow[0]["gift_n"])], [0, 0, 1], "强设对照：无信号、地面不变、计数照样 +1")
	_close(pf, "m585_nat2f")


static func frame_replace(t: TestCase, root: Window) -> void:
	t.begin("MOD-585 替换候选：种子 2 逐张换上再 pick；即时三张 / 以后触发三张 / 育种（pick 不重查资格）")
	var pr := _open(root, "m585_rep", 2)
	var m: Mod585Run = pr[1]
	var want := {HERB: "给了", FOOD: "给了", SOW: "给了", &"god_nature_harvest": "正常未触发", &"god_nature_seed": "正常未触发",
		&"god_nature_talk": "正常未触发", &"god_nature_breed": "不给道具"}
	for cid in want:
		var r := m.replace(cid)
		t.eq(String(r["picked"]), String(cid), "%s：pick 成功" % cid)
		t.eq(String(r["outcome"]), String(want[cid]), "%s：%s" % [cid, want[cid]])
		t.eq(int(r["draws"]), 0, "%s：没抽选牌签" % cid)
		if String(want[cid]) == "给了":
			t.eq(String(r["gifts"][0]["def"]), String(r["predict"]), "%s：给的 = 预测" % cid)
	var b: Dictionary = m.book[m.book.size() - 1]
	t.check(not bool(b["eligible"]), "育种换上时本没有资格（背包里没种子）")
	_close(pr, "m585_rep")


static func frame_missing(t: TestCase, root: Window) -> void:
	t.begin("MOD-585 人为缺数据（只这一局副本）：药材全锁 → 空池；权重全 0 → 兜底最低档；只第 4 档有权重 → 落到 2、最低档够不到")
	var pr := _open(root, "m585_miss", 2)
	var m: Mod585Run = pr[1]
	var orig: ItemDatabase = m.flow.items
	var locked0 := orig._locked.size()
	var lk := m.lock_kind(&"herb")
	t.eq(lk.size(), 2, "锁两件药材")
	t.eq(orig._locked.size(), locked0, "原道具表不动")
	t.eq(String(P.audit(m.run)[HERB]["verdict"]), "空池", "核对：空池")
	var r := m.replace(HERB)
	t.eq(String(r["outcome"]), "空池未给", "选了：空池未给")
	t.eq(int(r["gift_n"]), 1, "赠物计数照样 +1")
	_close(pr, "m585_miss")
	var pw := _open(root, "m585_w0", 2)
	var mw: Mod585Run = pw[1]
	var orig_def: RunBuffDef = mw.lv.card_def(FOOD)
	mw.set_weights(FOOD, [0, 0, 0, 0, 0])
	var aw: Dictionary = P.audit(mw.run)[FOOD]
	t.eq(String(aw["verdict"]), "权重不足", "核对：权重不足")
	var rw := mw.replace(FOOD)
	t.eq(String(rw["outcome"]), "给了", "宿主兜底照给")
	t.eq(int(rw["gifts"][0]["r"]), 0, "落最低一档")
	t.eq(String(rw["gifts"][0]["def"]), String(rw["predict"]), "= 预测")
	mw.set_weights(HERB, [0, 0, 0, 0, 1])
	var ah: Dictionary = P.audit(mw.run)[HERB]
	t.eq(String(ah["verdict"]), "可发（部分够不到）", "核对：dried_herbs 够不到")
	var rh := mw.replace(HERB)
	t.eq(String(rh["gifts"][0]["def"]), "datura_flower", "落到第 2 档")
	if orig_def != null:
		t.eq(float(LevelModule.god_card_of(orig_def).values.get("w0", -1)), 50.0, "原牌表不动")
	_close(pw, "m585_w0")


static func frame_readonly(t: TestCase, root: Window) -> void:
	t.begin("MOD-585 反复只读核对：每次选牌前核三遍 vs 不核，摆牌、所选、赠物、计数逐条相同；核前后指纹相同")
	var pa := _open(root, "m585_ro_a", 2)
	var pb := _open(root, "m585_ro_b", 2)
	var ma: Mod585Run = pa[1]
	var mb: Mod585Run = pb[1]
	var f0 := P.fingerprint(ma.run)
	for i in 3:
		P.audit(ma.run)
		P.items(ma.run, &"nature")
	t.eq(P.fingerprint(ma.run), f0, "核三遍：draws、gift_n、摆牌、地面、存档不变")
	var ra := ma.natural(5, 3)
	var rb := mb.natural(5, 0)
	t.eq(ra.size(), rb.size(), "步数相同")
	for i in mini(ra.size(), rb.size()):
		t.eq([ra[i]["offer"], ra[i]["card"], (ra[i]["gifts"] as Array).map(func(g: Dictionary) -> String: return String(g["def"])), ra[i]["gift_n"]],
			[rb[i]["offer"], rb[i]["card"], (rb[i]["gifts"] as Array).map(func(g: Dictionary) -> String: return String(g["def"])), rb[i]["gift_n"]], "第 %d 步相同" % (i + 1))
	_close(pa, "m585_ro_a")
	_close(pb, "m585_ro_b")
