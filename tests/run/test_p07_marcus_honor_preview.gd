## P07-L2-20 A1 the phalera swap preview ([P07MarcusHonorPreview]): stage rows read from the real phalera config
## (bronze 0 / silver 3 / gold 8 / gilded 15 / laurel 25, cells and gains replaced per stage, never summed); the
## lent-bag layout loses one free bag cell (17 -> 16) when the phalera moves into the leather bag and gets it back when
## it moves out; on the constructed item board the four neighbours, the diagonals and the distance-two cells each add
## their dagger, a dagger hit on two cells counts once, the buckler is never a beneficiary and one dagger is never
## reached; moving to the edge clips the circle and lists gained, kept and lost per instance; 2->3, 7->8, 14->15,
## 24->25 and 7 + an elite win (10) change only the stage; every refusal keeps "after" = "before" (no stale trial);
## a stage left in the instance is overridden by the points; the drill is listed apart and stays when a weapon leaves
## the circle; the lit set equals the compiler's own links on the same copy; nothing touches the real board, the
## random stream, the uid counter or user://.
extends RefCounted

const P := preload("res://core/run/faith/p07_marcus_honor_preview.gd")
const S := preload("res://core/run/faith/p07_marcus_honor_preview_samples.gd")


static func _phalera() -> ItemDef:
	return S.items_db().get_def(P.PIN_ID)


static func run_stage_rows(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 阶位表读实际配置：0 铜 / 3 银 / 8 金 / 15 鎏金 / 25 桂冠，四邻 / 八格 / 十二格，加成 0 / 5 / 10 / 15 / 20，逐阶覆盖不累加")
	var d := _phalera()
	t.not_null(d, "军功牌定义在")
	var want := [
		[0, 0, "铜", 3, 4, 0], [2, 0, "铜", 3, 4, 0], [3, 1, "银", 8, 4, 5], [7, 1, "银", 8, 4, 5], [8, 2, "金", 15, 8, 10],
		[14, 2, "金", 15, 8, 10], [15, 3, "鎏金", 25, 12, 15], [24, 3, "鎏金", 25, 12, 15], [25, 4, "桂冠", -1, 12, 20],
		[40, 4, "桂冠", -1, 12, 20],
	]
	for w in want:
		var r := P.stage_row(d, int(w[0]))
		var amounts: Array = (r["mods"] as Array).map(func(m): return int(m["amount"]))
		var pct := int(w[5])
		t.eq([r["stage"], r["name"], r["next_after"], (r["cells"] as Array).size(), amounts],
			[w[1], w[2], w[3], w[4], [] if pct == 0 else [pct, pct, -pct]], "%d 点：%s" % [w[0], w[2]])
	t.eq([P.stage_row(d, 0)["position_only"], P.stage_row(d, 3)["position_only"]], [true, false], "铜阶只有位置，银阶起有加成")
	t.eq([P.stage_row(d, 2)["left"], P.stage_row(d, 7)["left"], P.stage_row(d, 25)["left"]], [1, 1, 0], "距下一门槛的点数，满阶 0")
	t.eq([P.stage_row(d, 0, "en")["name"], P.stage_row(d, 25, "en")["name"], P.stage_row(d, 7, "en")["next_name"]],
		["Bronze", "Laurel", "Gold"], "英文阶名读配置")
	var gold: Array = P.stage_row(d, 8)["mods"]
	t.eq(gold.map(func(m): return [m["stat"], m["mode"]]), [["damage", "mult"], ["haste", "mult"], ["stamina_cost", "mult"]],
		"金阶三条：伤害、急速、耗耐，都是乘算")
	t.eq([P.mods_text(gold), P.mods_text(gold, "en")], ["伤害 +10%，急速 +10%，耗耐 -10%", "Damage +10%, Haste +10%, Stamina cost -10%"],
		"加成文字")
	var w7 := P.after_win(d, 7, &"elite")
	t.eq([w7["gain"], w7["after"], w7["stage_before"], w7["stage_after"], w7["up"]], [3, 10, 1, 2, true], "7 点胜精英 +3 到 10，银升金")
	t.eq([P.after_win(d, 7, &"battle")["after"], P.after_win(d, 0, &"core")["after"]], [8, 5], "普通 +1，核心 +5")


static func _case(id: String) -> Dictionary:
	for c in S.CASES:
		if String(c["id"]) == id:
			return c
	return {}


static func run_cases(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 卡面样本：空包移入 A 中心 17→16 再退回，有物盘四阶逐件受益，移到边缘裁切，四个门槛与 7 点胜精英，六种拒绝")
	t.eq(S.CASES.size(), 20, "二十个样例")
	for c in S.CASES:
		var r := S.run(c)
		t.eq(S.misses(r), [], "%s（%s）" % [c["id"], S.SAMPLES[c["sample"]]])


static func run_board_samples(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 借包空摆 17 格、有物盘按实际占用 5 格；军功牌在自带底板上不占包格，移进包里占一格")
	var e := S.build("loan_empty")
	var b: GridInventory = e["board"]
	t.eq([e["bad"], P.free_cells(b).size(), P.origin_ok(b, S.PIN_UID)], [[], 17, true], "空摆三包 17 格，军功牌原位合法")
	t.eq(b.bag_at(S.PIN_AT), GridInventory.EMPTY_UID, "军功牌原位不在包上")
	var i := S.build("loan_items")
	t.eq([i["bad"], P.free_cells(i["board"]).size()], [[], 5], "有物盘：五把匕首一面小盾放得下，剩 5 格")
	var cells: Array = P.free_cells(i["board"])
	cells.sort()
	t.eq(cells, [Vector2i(0, 1), Vector2i(0, 2), Vector2i(0, 3), Vector2i(5, 1), Vector2i(6, 1)], "空格是 A 左列三格与 B 右两格")
	var into := P.preview(b, S.PIN_UID, 0, Vector2i(1, 2))
	t.eq([into["ok"], into["free_delta"], (into["after"]["free_cells"] as Array).has(Vector2i(1, 2))], [true, -1, false], "移进 A 中心少一格，那一格不再空")
	t.eq([b.get_item(S.PIN_UID).origin, P.free_cells(b).size()], [S.PIN_AT, 17], "预览不动原棋盘")


static func run_circle_details(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 同一件跨两格只记一次、命中格数单列；盾与空格不算受益者；边缘裁切；圈内名单与编译器的连结一致")
	var s := S.build("loan_items")
	var b: GridInventory = s["board"]
	var gold := P.view(b, S.PIN_UID, 8)
	var k1 := int(s["uids"]["K1"])
	var rows: Array = gold["lit"].filter(func(e): return int(e["uid"]) == k1)
	t.eq([rows.size(), rows[0]["hits"] if rows.size() > 0 else 0], [1, 2], "K1 在上方与右上两格各被覆盖，名单只出现一次，命中 2 格")
	t.eq(S.shorts(s, gold["skipped"]), ["S1"], "格挡盾在圈内也不受益")
	t.eq(gold["skipped"][0]["why"], P.SKIP_NOT_WEAPON, "原因：不是武器")
	t.eq([(gold["cells"] as Array).size(), (gold["clipped"] as Array).size()], [8, 0], "金阶在中间八格全在盘内")
	var edge := P.view(b, S.PIN_UID, 8, Vector2i(0, 2))
	t.eq([(edge["cells"] as Array).size(), edge["clipped"]], [5, [Vector2i(-1, 1), Vector2i(-1, 2), Vector2i(-1, 3)]], "靠左边：三格裁掉")
	var k := S.build("loan_items")
	for pts in [3, 8, 15, 25]:
		var copy := P.trial_board(k["board"], S.PIN_UID, pts)
		var spec := BattleCompiler.compile_board(copy)
		var linked: Array = Array(spec.item_of(S.PIN_UID).linked_uids)
		linked.sort()
		t.eq(linked, P.lit_uids(P.view(k["board"], S.PIN_UID, pts)), "%d 点：圈内名单 = 编译器给军功牌的连结" % pts)
	var bronze := BattleCompiler.compile_board(P.trial_board(k["board"], S.PIN_UID, 0))
	t.eq([Array(bronze.item_of(S.PIN_UID).linked_uids), S.shorts(k, P.view(k["board"], S.PIN_UID, 0)["lit"])], [[], ["K1", "K2"]],
		"铜阶编译器不连结（没有加成），预览照样标出位置上的武器")
	var silver := BattleCompiler.compile_board(P.trial_board(k["board"], S.PIN_UID, 3))
	var k2 := int(k["uids"]["K2"])
	var k5 := int(k["uids"]["K5"])
	t.eq([Array(silver.item_of(k5).linked_uids).has(S.PIN_UID), Array(silver.item_of(k2).linked_uids).has(S.PIN_UID)], [false, true],
		"K5 不在任何圈里，K2 连着军功牌")


static func run_refusals(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 拒绝原因：占用、出界、同位、缺格、包不收、钉死、没有牌、原位不合规、点数不对；拒绝后试摆列与当前列相同，不沿用上次合法试摆")
	var s := S.build("loan_items")
	var b: GridInventory = s["board"]
	var ok := P.preview(b, S.PIN_UID, 8, Vector2i(0, 2))
	t.eq(ok["ok"], true, "先试一个合法落点")
	var bad := P.preview(b, S.PIN_UID, 8, Vector2i(2, 2))
	t.eq([bad["ok"], bad["why"], bad["after"] == bad["before"], P.lit_uids(bad["after"]) == P.lit_uids(ok["after"])],
		[false, P.WHY_TAKEN, true, false], "再点占用格：拒绝，试摆列回到当前摆法，不留上一次的结果")
	t.eq([bad["gained"], bad["lost"], bad["free_delta"]], [[], [], 0], "拒绝时没有增减")
	t.eq(P.preview(b, S.PIN_UID, 8, Vector2i(-1, 0))["why"], P.WHY_OUT, "左上角外一格：出界")
	t.eq(P.preview(b, 12345, 8, Vector2i(0, 2))["why"], P.WHY_NO_PIN, "没有这枚牌")
	t.eq(P.compare(b, S.PIN_UID, 8, -1, P.HERE)["why"], P.WHY_BAD_POINTS, "负点数")
	var broken := S.build("loan_items")
	var copy: GridInventory = (broken["board"] as GridInventory)
	copy.get_item(S.PIN_UID).origin = Vector2i(5, 5)
	t.eq(P.preview(copy, S.PIN_UID, 8, Vector2i(0, 2))["why"], P.WHY_BAD_ORIGIN, "记录的原位与格表不一致：先不比较")
	t.eq(P.compare(b, S.PIN_UID, 8, 8, P.HERE)["why"], P.WHY_SAME, "原地、同点数：就是现在")
	t.eq(P.compare(b, S.PIN_UID, 8, 15, Vector2i(3, 2))["ok"], true, "原地但点数变了：照常比较")
	for w in P.WHYS:
		t.check(P.text(w, "en") != w and P.text(w) != w, "%s 有中英文" % w)


static func run_stage_override(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 阶位按点数算，实例上留下的旧阶被覆盖；预览不改实例上的军功")
	var s := S.build("loan_items")
	var b: GridInventory = s["board"]
	var pin := b.get_item(S.PIN_UID)
	pin.state[GrowthProfile.STAGE_KEY] = 4
	pin.state[GrowthProfile.HONOR_KEY] = 30
	var v := P.view(b, S.PIN_UID, 10)
	t.eq([v["stage"], v["name"], (v["cells"] as Array).size(), (v["mods"] as Array).map(func(m): return int(m["amount"]))],
		[2, "金", 8, [10, 10, -10]], "实例记着桂冠 30 点，按 10 点看：金阶八格，加成 10 不是 30")
	P.win_preview(b, S.PIN_UID, 7, &"elite")
	P.preview(b, S.PIN_UID, 8, Vector2i(0, 2))
	t.eq([pin.state[GrowthProfile.STAGE_KEY], pin.state[GrowthProfile.HONOR_KEY], pin.origin], [4, 30, S.PIN_AT], "实例上的阶、点数、位置都没动")


static func run_drill(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 操练与增益圈分列：五把匕首都有耗耐 -20%、重量 -20%，盾和军功牌没有；移出圈仍保留")
	var s := S.build("loan_items")
	var b: GridInventory = s["board"]
	var rows := P.drill_rows(b, S.marcus())
	t.eq(S.shorts(s, rows), ["K1", "K2", "K3", "K4", "K5"], "操练只给带武器标签的")
	t.eq([rows[0]["mods"], rows[0]["weight_pct"]], [[{"stat": "stamina_cost", "mode": "mult", "amount": -20.0}], -20], "耗耐 -20%、重量 -20%")
	var moved := P.preview(b, S.PIN_UID, 8, Vector2i(0, 2))
	var after := P.trial_board(b, S.PIN_UID, 8, Vector2i(0, 2))
	t.eq([S.shorts(s, moved["lost"]), S.shorts(s, P.drill_rows(after, S.marcus()))], [["K1", "K2"], ["K1", "K2", "K3", "K4", "K5"]],
		"K1、K2 移出圈后仍在操练名单里")
	var andreus := load("res://data/characters/andreus.tres") as CharacterDef
	t.eq(P.drill_rows(b, andreus), [], "别的角色没有操练")


static func _user_files(dir := "user://") -> Dictionary:
	var out := {}
	var d := DirAccess.open(dir)
	if d == null:
		return out
	for f in d.get_files():
		var path := dir.path_join(f)
		out[path] = FileAccess.get_md5(path)
	for sub in d.get_directories():
		if not sub in ["logs", "shader_cache", "vulkan", "objectdb_snapshots"] and not sub.begins_with("."):
			out.merge(_user_files(dir.path_join(sub)))
	return out


static func run_clean(t: TestCase) -> void:
	t.begin("P07-L2-20 A1 · 预览不取全局随机、不动物品编号、不写 user://")
	S.items_db()
	var files := _user_files()
	var uid0 := ItemInstance._next_uid
	seed(20261220)
	var want := randi()
	seed(20261220)
	for c in S.CASES:
		S.run(c)
		S.run(c, "en")
	t.eq([randi() == want, ItemInstance._next_uid == uid0, _user_files() == files], [true, true, true], "随机流、编号、user:// 都没动")
