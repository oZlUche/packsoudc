## DAILY-01 今天的路、这周的路：同一天在哪开都一样；六十天的那一身都配得出来、摆得下、在 90～120 金；
## 主存档只多钱、一件稀有和木牌上的一行；半路退出、跨零点、改日期；这周的路守两条规矩
extends RefCounted

const Link := preload("res://tests/run/test_link_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "road_01"
const DAY := "2026-12-24"


static func _flow(keep := false) -> GameFlow:
	var c := Link._content()
	var f := Support.flow(c, PREFIX, 10000.0, null, keep)
	if not keep:
		RoadTrip.drop_files(RoadTrip.path_of(f.save_path), RoadTrip.path_of(f.meta_path))
	f.chapters.assign(ContentPaths.load_typed("res://data/chapters", ChapterDef))
	f.characters.assign(ContentPaths.load_typed("res://data/characters", CharacterDef))
	Support.pass_tutorials(f)
	return f


static func _plan(f: GameFlow, kind: StringName, key: String) -> Dictionary:
	return SameRoad.plan(kind, key, f.chapters, f.characters, f.items)


## 主存档去掉这一趟该动的三样，剩下的一字不差
static func _rest(m: MetaState) -> String:
	var d := m.to_dict()
	for key in ["funds", "roads"]:
		d.erase(key)
	return JSON.stringify(d)


## 不走图，直接当场撤离结算
static func _finish(f: GameFlow, won := true) -> void:
	f.run.phase = RunState.Phase.EXTRACTED if won else RunState.Phase.DEFEATED
	f._settle_run()


static func run_dates(t: TestCase) -> void:
	t.begin("DAILY-01 · 日期：一周从星期一算，跨年、闰日都对；种子只看日期")
	t.eq(SameRoad.key_of(SameRoad.WEEK, DAY), "2026-12-21", "星期四属于星期一开头的那周")
	t.eq(SameRoad.key_of(SameRoad.WEEK, "2026-12-21"), "2026-12-21", "星期一就是自己")
	t.eq(SameRoad.key_of(SameRoad.WEEK, "2027-01-03"), "2026-12-28", "跨年的星期天")
	t.eq(SameRoad.back("2028-03-01", 1), "2028-02-29", "闰日")
	t.eq(SameRoad.recent(SameRoad.DAY, DAY).size(), 7, "七天")
	t.eq(SameRoad.recent(SameRoad.WEEK, DAY), ["2026-12-21", "2026-12-14", "2026-12-07", "2026-11-30"] as Array[String], "四周")
	t.eq(SameRoad.seed_of(SameRoad.DAY, DAY), SameRoad.seed_of(SameRoad.DAY, DAY), "种子一样")
	t.check(SameRoad.seed_of(SameRoad.DAY, DAY) != SameRoad.seed_of(SameRoad.WEEK, DAY), "两种路种子不同")


static func run_plans(t: TestCase) -> void:
	t.begin("DAILY-01 · 六十天、八周：都配得出来，两件武器一件防身的，90～120 金，在盘上摆得下")
	var f := _flow()
	for i in 68:
		var kind := SameRoad.DAY if i < 60 else SameRoad.WEEK
		var key := SameRoad.back(DAY, -i) if i < 60 else SameRoad.back("2026-12-21", -7 * (i - 60))
		var p := _plan(f, kind, key)
		var who := f.character_of(p["character"])
		var worth := 0
		var arms := 0
		for row: Dictionary in p["layout"]:
			var d := f.items.get_def(StringName(String(row["id"])))
			worth += 0 if d.is_bag else ItemValue.of(d)
			arms += 1 if d.has_tag(&"weapon") else 0
		t.check(worth >= SameRoad.KIT_MIN and worth <= SameRoad.KIT_MAX, "%s %d 金" % [key, worth])
		t.check(arms >= 1, "%s 有武器" % key)
		var board := SameRoad.start_board(p, who, f.items)
		t.eq(board.item_count(), SameRoad.board_for(who, f.items).item_count() + (p["layout"] as Array).size(), "%s 都摆得下" % key)
		t.eq((p["rules"] as Array).size(), int(SameRoad.RULES[kind]), "%s 几条规矩" % key)


static func run_same(t: TestCase) -> void:
	t.begin("DAILY-01 · 同一天开三次（中间换一次语言、存读一次）：图、装备、敌人逐项一样；没解锁的角色也能走")
	var seen: Array[String] = []
	var was := UiText.lang
	for i in 3:
		var f := _flow()
		UiText.lang = "en" if i == 1 else "zh"
		f._road_plans[SameRoad.paid_key(SameRoad.DAY, SameRoad.key_of(SameRoad.DAY, SameRoad.today()))] = _plan(f, SameRoad.DAY, "2027-01-0%d" % 9)
		t.check(f.start_road(SameRoad.DAY), "出发")
		if f.run == null:
			UiText.lang = was
			return
		if i == 2:
			f.save_and_quit()
			t.check(f.has_save() and f.road == null, "半路退出，档还在")
			t.check(f.continue_game() and f.road != null, "接着走")
		var d := f.run.to_dict()
		for key in ["run_id", "saved_at"]:
			d.erase(key)
		seen.append(JSON.stringify([d["map"], d["board"], d["storage"]], "", true))
		f.leave_road()
	UiText.lang = was
	t.check(seen[0] == seen[1], "换语言一样")
	t.check(seen[0] == seen[2], "读档一样")


static func run_settle(t: TestCase) -> void:
	t.begin("DAILY-01 · 结算：头一次撤离给钱，第二次不给；战败没分；主存档除了钱和木牌一字不变；别的计数不动")
	var f := _flow()
	f.meta.funds = 500
	f.save_meta()
	var before := _rest(f.meta)
	t.check(f.start_road(SameRoad.DAY), "出发")
	var key := f.road.key
	_finish(f, false)
	t.eq([f.road.row["total"], SameRoad.best(f.road.home, SameRoad.DAY, key)], [0, {}], "战败没分、不记")
	f.finish_result()
	t.eq([f.road, f.run, f.meta.funds, f.has_save()], [null, null, 500, false], "回营，什么也没多")
	t.check(f.start_road(SameRoad.DAY), "再来一次")
	var clock := CountdownModule.of(f.run).left()
	var body := f.run.vitality.current
	_finish(f)
	var row := f.road.row
	t.eq(int(row["total"]), int(row["value"]) + clock * 5 + body * 10, "分 = 带出价值 + 行动 ×5 + 体力 ×10")
	t.eq(row["gold"], 40, "头一次 40 金")
	f.finish_result()
	t.eq(f.meta.funds, 540, "钱到了")
	t.eq(int(SameRoad.best(f.meta, SameRoad.DAY, key)["total"]), int(row["total"]), "木牌上记着")
	t.eq(_rest(f.meta), before, "别的一字不变")
	t.eq(_rest(MetaSave.read(f.items, f.meta_path, f.meta_rules)), before, "盘上的也是")
	t.check(f.start_road(SameRoad.DAY), "第三次")
	_finish(f)
	t.check(not f.road.row.has("gold"), "不再给钱")
	f.finish_result()
	t.eq(f.meta.funds, 540, "还是 540")


static func run_midnight(t: TestCase) -> void:
	t.begin("DAILY-01 · 跨零点、改日期：走到一半日子变了，还记在出发那天；日期往回调不会再领一次")
	var f := _flow()
	var today := SameRoad.today()
	f._road_plans[SameRoad.paid_key(SameRoad.DAY, today)] = _plan(f, SameRoad.DAY, "2027-01-09")     # 出发那天是 01-09，回来已经是别的日子
	t.check(f.start_road(SameRoad.DAY), "出发")
	f.save_and_quit()
	f.continue_game()
	t.eq(f.road.key, "2027-01-09", "读回来还是出发那天的")
	_finish(f)
	f.finish_result()
	t.check(not SameRoad.best(f.meta, SameRoad.DAY, "2027-01-09").is_empty() and SameRoad.best(f.meta, SameRoad.DAY, today).is_empty(), "分记在出发那天")
	var row := {"total": 1, "steps": 1, "bag": [], "size": [1, 1]}
	for i in 10:
		SameRoad.record(f.meta, SameRoad.DAY, SameRoad.back("2027-01-09", -i), row)
	t.eq((f.meta.roads["day"] as Dictionary).size(), 7, "只留七天")
	t.check(not SameRoad.record(f.meta, SameRoad.DAY, "2027-01-09", row), "调回那一天也不再算头一次")


static func run_week(t: TestCase) -> void:
	t.begin("DAILY-01 · 这周的路：大图，两条规矩一起守，存读以后还在；头一次 120 金和一件稀有")
	var f := _flow()
	var p := f.road_plan(SameRoad.WEEK)
	t.check(f.start_road(SameRoad.WEEK), "出发")
	if f.run == null:
		return
	t.eq([f.run.scale_id(), RuleRunModule.rule_of(f.run)], [&"large", BoardVow.join(p["rules"])], "大图、两条")
	var calm := RuleRunModule.of(f.run)
	t.check(calm._calm(), "迈出第一步之前，配好的那一身还能摆")
	f.save_and_quit()
	f.continue_game()
	t.eq([RuleRunModule.rule_of(f.run), f.run.board.vow.rule], [BoardVow.join(p["rules"]), BoardVow.join(p["rules"])], "读档还守着")
	var had := f.road.home.warehouse.item_count()
	_finish(f)
	t.eq([f.road.row["gold"], f.road.row["rare"], f.road_gift.id], [120, String(p["rare"]), p["rare"]], "钱和稀有")
	f.finish_result()
	t.eq(f.meta.warehouse.item_count(), had + 1, "进了仓库")
	t.check(Commissions.active == f.meta.commissions, "委托簿换回自己那本")


static func run_two_rules(t: TestCase) -> void:
	t.begin("DAILY-01 · 两条规矩：各拦各的；单条的写法和以前一样")
	var c := Link._content()
	var both := BoardVow.join([BoardVow.NO_DROP, BoardVow.EACH_ONCE])
	t.check(BoardVow.valid(both) and not BoardVow.valid(&"") and not BoardVow.valid(&"rule_no_drop+nope"), "认得的才算")
	var b := GridInventory.new(Vector2i(6, 6), 1, true)
	b.place(ItemInstance.create(c.items.get_def(&"bag_leather")), Vector2i.ZERO)
	b.vow = BoardVow.new(both)
	var one := ItemInstance.create(c.items.get_def(&"shortsword"))
	t.check(b.try_add(one), "头一件")
	t.check(not b.try_add(ItemInstance.create(c.items.get_def(&"shortsword"))), "一样一件")
	t.check(b.vow_keeps(one.uid), "拿了就是拿了")
	t.eq(GridInventory.from_dict(JSON.parse_string(JSON.stringify(b.to_dict())), c.items).vow.rule, both, "存读")
	t.eq(BoardVow.name_of(BoardVow.NO_DROP), UiText.t("rule.name_no_drop"), "单条的名字没变")


static func run_share(t: TestCase) -> void:
	t.begin("DAILY-01 · 能复制的一行：日期、分、步数，方块拼出背包")
	var c := Link._content()
	var row := {"total": 321, "steps": 9, "size": [4, 3], "bag": [{"id": "bag_leather", "origin": [0, 0], "rot": 0}, {"id": "knife", "origin": [0, 0], "rot": 0}]}
	var text := SameRoad.share_text(SameRoad.DAY, DAY, row, c.items)
	var lines := text.split("\n")
	t.check(lines[0].contains(DAY) and lines[0].contains("321") and lines[0].contains("9"), lines[0])
	t.eq([lines.size(), lines[1].length()], [4, 4], "四乘三")
	t.eq(lines[1].unicode_at(0), SameRoad.COLORS[0], "小刀那格上了色")
	t.eq(lines[1].unicode_at(3), SameRoad.OUTSIDE, "包外")
