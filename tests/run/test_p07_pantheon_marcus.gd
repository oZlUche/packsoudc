## P07-L1-23 万神院分组目录里的马库斯两项（[P07PantheonMarcus]）核心：
## 角色组并列两项、各有固定 ID；只有接上的才列（A1 只有协防），马库斯不在就不列，不看信仰；标「仅演练」、中英文齐；
## 协防演练从「一面一面加圆盾」开始：5 → 7 → 9 → 11，切到同盘原规则回 5，切回 11，撤一面 9；
## 天生格挡比盾组高时它胜出；身份不明的物品层不进盾组。
## A2：军功牌从「空包」开：移进去 17 → 16，回原位 17；金阶边角 K4 新增、K3 保留；出界 / 重叠写原因；两次练习各用各的副本
## （试完军功牌再开协防仍从第一面盾 5 开始）。全程只读：不取随机流、不动物品编号。
extends RefCounted

const M := preload("res://core/run/p07/p07_pantheon_marcus.gd")
const G := preload("res://core/run/p07/p07_pantheon_groups.gd")
const PR := preload("res://core/run/faith/p07_marcus_guard_practice.gd")
const GD := preload("res://core/run/faith/p07_marcus_guard.gd")
const PH := preload("res://core/run/faith/p07_marcus_honor_preview_practice.gd")
const HP := preload("res://core/run/faith/p07_marcus_honor_preview.gd")

const ONE := 10000


static func _flow() -> GameFlow:
	var f := GameFlow.new()
	f.faith_defs = FaithDef.load_all()
	f.characters = GameFlow.load_characters()
	f.items = ItemDatabase.new()
	f.items.load_dir()
	f.meta = MetaState.new()     # 构造：空账号
	f.settings = GameSettings.new()
	f.settings.earth_trial = true
	f.settings.p07_faith_runs = true
	f.settings.p07_battle_coins = true
	f.settings.p07_encounter = true
	return f


static func _ids(rows: Array) -> Array:
	return rows.map(func(r: Dictionary) -> StringName: return StringName(String(r["id"])))


static func run_rows(t: TestCase) -> void:
	t.begin("P07-L1-23 A1 + A2 · 角色组并列马库斯两项：固定 ID；两项都接上；马库斯不在不列；不看信仰；仅演练；中英文")
	var f := _flow()
	t.eq([M.GUARD, M.HONOR], [&"marcus_guard", &"marcus_honor"], "两个固定 ID")
	t.eq([G.group_of(M.GUARD), G.group_of(M.HONOR)], [G.ROLES, G.ROLES], "都在角色组")
	t.eq((G.MEMBERS[G.ROLES] as Array).slice(0, 4), [P07PantheonPlay.FAITHLESS, P07PantheonPlay.OPENER, G.STAR, G.SCAVENGER], "角色组原四项原样在前")
	t.eq(_ids(M.rows(f)), [M.GUARD, M.HONOR], "A2：协防、军功牌两项都接上")
	var all := _ids(G.all_rows(f))
	var base := _ids(P07PantheonPlay.rows(f)) + Array(G.EXTRA)
	t.eq(all.slice(0, base.size()), base, "原十项原样在前")
	t.eq(all.slice(base.size()), [M.GUARD, M.HONOR], "马库斯两项接在最后（旧十项加两项）")
	t.eq(_ids(G.rows(f, G.ROLES)), [P07PantheonPlay.FAITHLESS, P07PantheonPlay.OPENER, G.STAR, G.SCAVENGER, M.GUARD, M.HONOR], "角色组：原四项 + 马库斯两项")
	for r in M.rows(f):
		t.eq(r["tags"], [P07PantheonPlay.TAG_ROLE, P07PantheonPlay.TAG_PRACTICE] as Array[String], "%s：标「角色演练」「仅演练」" % r["id"])
	var keep := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		var row: Dictionary = G.rows(f, G.ROLES).filter(func(x: Dictionary) -> bool: return StringName(String(x["id"])) == M.GUARD)[0]
		t.eq([row["name"], row["line"]], [M.tx("n_marcus_guard"), M.tx("m_marcus_guard")], "%s：名字与一句玩法" % lang)
		t.eq(row["choice"], G.tx("choice") % M.tx("c_marcus_guard"), "%s：要做的选择（分组目录的格式）" % lang)
		for id in M.IDS:
			for k in ["n_", "m_", "c_"]:
				t.check(M.tx(k + String(id)) != k + String(id) and G.tx(k + String(id)) == M.tx(k + String(id)), "%s：%s%s 有字，分组目录读得到" % [lang, k, id])
	UiText.lang = "zh"
	t.eq(M.tx("n_marcus_guard"), "马库斯 · 多一面盾能多挡多少", "卡面名字（中）")
	t.eq(M.tx("n_marcus_honor"), "马库斯 · 军功牌放哪一格", "卡面名字（中）")
	t.check(M.tx("m_marcus_guard").contains("改信后也在"), "写明是马库斯自带规则，改信后也在")
	UiText.lang = keep
	f.faith_defs = {}
	t.eq(_ids(M.rows(f)), [M.GUARD, M.HONOR], "没有任何神的定义：照样列（不加信仰门槛）")
	var keep_chars := f.characters
	f.characters = keep_chars.filter(func(c: CharacterDef) -> bool: return c.id != M.CHAR) as Array[CharacterDef]
	t.eq([M.rows(f), M.character(f)], [[] as Array[Dictionary], null], "马库斯不在：不列")
	t.check(not _ids(G.all_rows(f)).has(M.GUARD), "目录也不列")
	f.characters = keep_chars
	t.check(not M.ready(null, M.GUARD) and not M.ready(f, &"marcus") and not M.ready(f, &"marcus_formation"), "没有流程 / 旧版马库斯：都不算")
	t.eq(G.nearest(M.GUARD, [P07PantheonPlay.OPENER, G.SCAVENGER, M.HONOR]), M.HONOR, "协防失效：焦点先往后给军功牌（同组）")
	t.eq(G.nearest(M.HONOR, [P07PantheonPlay.OPENER, G.SCAVENGER]), G.SCAVENGER, "两项都失效：往前给拾荒者")


static func run_add_up(t: TestCase) -> void:
	t.begin("P07-L1-23 A1 · 协防从「一面一面加圆盾」开：5 → 7 → 9 → 11；切到同盘原规则回 5；切回 11；撤一面 9")
	t.eq(M.AT[M.GUARD], "add_up", "卡面指定的路线")
	var steps := PR.walk(M.AT[M.GUARD])
	var wins: Array = steps.map(func(s: Dictionary) -> int: return int(s["snap"]["win"]))
	t.eq(wins, [5 * ONE, 7 * ONE, 9 * ONE, 11 * ONE, 5 * ONE, 11 * ONE, 9 * ONE], "格挡：5 → 7 → 9 → 11 → 原规则 5 → 11 → 撤一面 9")
	t.eq(steps.map(func(s: Dictionary) -> String: return String(s["id"])),
		["", "put:2:3,1", "put:3:1,3", "put:4:3,3", "ch:andreus", "ch:marcus", "take:4"], "依次放三面圆盾，切到别人（同盘原规则），切回，撤第四面")
	t.check(steps.all(func(s: Dictionary) -> bool: return bool(s["ok"])), "每一步都放得进")
	var replay := PR.walk(M.AT[M.GUARD])
	t.eq(replay.map(func(s: Dictionary) -> Dictionary: return s["snap"]), steps.map(func(s: Dictionary) -> Dictionary: return s["snap"]), "同一路线重走：每一步一样")


static func run_other_wins(t: TestCase) -> void:
	t.begin("P07-L1-23 A1 · 天生格挡比盾组高时胜出；身份不明的物品层不进盾组（不凭正编号推断是盾）")
	var p := PR.open("other_wins")
	var s0 := p.snapshot()
	t.eq([s0["win"], s0["from"]], [14 * ONE, GD.WIN_OTHER], "天生 14 压过盾组：胜出的是独立来源")
	var layers := [{"uid": 101, "id": &"round_shield", "value": 5 * ONE}, {"uid": 102, "id": &"round_shield", "value": 5 * ONE},
		{"uid": 103, "id": &"round_shield", "value": 5 * ONE}]
	var known := GD.compute(GD.input_from_layers(layers, true, {101: true, 102: true, 103: true}))
	var unknown := GD.compute(GD.input_from_layers(layers, true, {101: true, 102: true}))
	t.eq([known["win"], unknown["win"], unknown["group"], unknown["other_uid"]], [9 * ONE, 7 * ONE, 7 * ONE, 103],
		"第三层身份不明：盾组只算两面（7），它作独立来源留原编号 103")


static func run_clean(t: TestCase) -> void:
	t.begin("P07-L1-23 A1 · 只读：列目录、走协防路线都不取全局随机、不动物品编号、不写账号与设置")
	var f := _flow()
	var uid0 := ItemInstance._next_uid
	var meta0 := JSON.stringify(f.meta.to_dict())
	var set0 := JSON.stringify(f.settings.to_dict()) if f.settings.has_method("to_dict") else ""
	seed(20261223)
	var want := randi()
	seed(20261223)
	for _i in 3:
		G.all_rows(f)
		M.rows(f)
		PR.walk(M.AT[M.GUARD])
		PH.walk(M.AT[M.HONOR])
	var set1 := JSON.stringify(f.settings.to_dict()) if f.settings.has_method("to_dict") else ""
	t.eq([randi() == want, ItemInstance._next_uid == uid0, JSON.stringify(f.meta.to_dict()) == meta0, set1 == set0],
		[true, true, true, true], "随机流、物品编号、账号、设置都没动")


static func run_honor(t: TestCase) -> void:
	t.begin("P07-L1-23 A2 · 军功牌从「空包：挪进皮革包中心」开：移进去 17 → 16，回原位 17；金阶边角 K4 新增、K3 保留；出界、重叠写原因")
	t.eq(M.AT[M.HONOR], "into_bag", "卡面指定的样本")
	var steps := PH.walk(M.AT[M.HONOR])
	t.eq(steps.slice(0, 3).map(func(s: Dictionary) -> int: return int((s["snap"]["free"] as Array)[1])), [17, 16, 17], "包内空格：17 → 移进去 16 → 回原位 17")
	t.eq([steps[2]["ok"], steps[2]["why"]], [false, HP.WHY_SAME], "回原位那一下：试摆列回到原摆，写原因（原位）")
	var g := PH.open("gold_edge")
	g.step_next()
	var sh := g.shown()
	t.eq([sh["g"], sh["k"]], [["K4"], ["K3"]], "金阶挪到左边：K4 新增、K3 保留")
	var c := PH.open("corners")
	var whys: Array = []
	for _i in 5:
		var r := c.step_next()
		whys.append(String(r["why"]))
	t.eq([whys[2], whys[4]], [HP.WHY_OUT, HP.WHY_TAKEN], "出界、和别的物品重叠：拒绝并给原因")
	t.check(not c.refused_line("zh").is_empty() and not c.refused_line("en").is_empty(), "拒绝那一行写在报告里（中、英）")


static func run_apart(t: TestCase) -> void:
	t.begin("P07-L1-23 A2 · 两次练习各用各的副本：先把军功牌挪来挪去、再开协防仍从第一面盾 5；协防放满再开军功牌仍是 17 格空包")
	var h := PH.open(M.AT[M.HONOR])
	h.step_next()
	var guard := PR.open(M.AT[M.GUARD])
	t.eq([int(guard.snapshot()["win"]), int(guard.snapshot()["at"])], [5 * ONE, 0], "军功牌试摆过：协防仍从第一面盾 5、第 0 步开始")
	for _i in 3:
		guard.step_next()
	var h2 := PH.open(M.AT[M.HONOR])
	t.eq([h2.shown()["free"], str(h2.trial_at)], [[17, 17], str(HP.HERE)], "协防放满三面：军功牌仍是原样 17 格")
	t.eq(int(PR.open(M.AT[M.GUARD]).snapshot()["win"]), 5 * ONE, "关掉再开协防：又从 5 开始")
