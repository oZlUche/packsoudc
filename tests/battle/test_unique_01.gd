## UNIQUE-01：断弦、搭桥镜、空心环、逆秤 —— 每件只打破一条规则；同名第二件不起作用；只从指定地图的精英和首领身上掉
extends RefCounted

const CS := preload("res://tests/run/test_character_skills.gd")
const DM := preload("res://tests/ui/test_drag_markers_193.gd")
const HOME := {&"free_mode": &"snapped_string", &"clockwork_hourglass": &"bridge_mirror", &"thunder_ridge": &"hollow_ring", &"sunken_mine": &"false_scale"}


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


static func _put(board: GridInventory, db: ItemDatabase, id: StringName, at: Vector2i, rot: int = 0) -> ItemInstance:
	var inst := ItemInstance.create(db.get_def(id), rot)
	return inst if board.place(inst, at, rot) else null


static func _board() -> GridInventory:
	return GridInventory.new(Vector2i(8, 6), 0, false)


## 自己的体质：生命、耐力、每秒回耐
static func _spec(board: GridInventory, hp: float = 200.0, stamina: float = 12.0, regen: float = 0.0) -> CombatantSpec:
	var inp := CompileInput.new()
	inp.baseline = CombatantBaseline.new()
	inp.baseline.base_stats = {"max_hp": hp, "max_stamina": stamina, "regen_stamina": regen}
	return BattleCompiler.compile(board, inp)


static func _fight(me: CombatantSpec, foe: CombatantSpec, sec: float = 20.0) -> BattleResult:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return BattleSim.run(me, foe, rng, sec)


static func _dummy(hp: float = 100000.0) -> CombatantSpec:
	return _spec(_board(), hp)


static func _count(r: BattleResult, name: StringName, side: int, effect: String = "") -> int:
	var n := 0
	for raw in r.log:
		var e := raw as BattleEvent
		if e.name == name and e.side == side and (effect == "" or String(e.payload.get("effect", "")) == effect):
			n += 1
	return n


static func _effect(r: BattleResult, effect: String) -> Array[BattleEvent]:
	var out: Array[BattleEvent] = []
	for raw in r.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.EFFECT_RESOLVED and String(e.payload.get("effect", "")) == effect:
			out.append(e)
	return out


static func _dmg(spec: CombatantSpec, inst: ItemInstance) -> float:
	return StatMath.to_float(spec.item_of(inst.uid).stats.total_of(BattleStats.DAMAGE))


#region 数据
static func run_catalog(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 四件都在：紫装、形状、重量、说明留空；不进搜索、商店和敌人的随机配装；各归一张地图")
	var db := _db()
	var want := {&"snapped_string": [3, 2], &"bridge_mirror": [3, 3], &"hollow_ring": [8, 6], &"false_scale": [2, 10]}
	var cands := SearchSession.candidates(SearchRules.new(), db)
	var used := ""
	for dir: String in ["res://data/enemies", "res://data/loadouts", "res://data/market_stalls", "res://data/enemy_pools", "res://data/reward_pools"]:
		for f in DirAccess.get_files_at(dir):
			if f.ends_with(".tres"):
				used += FileAccess.get_file_as_string(dir.path_join(f))
	for id: StringName in want:
		var d := db.get_def(id)
		t.check(d != null, "%s 在" % id)
		if d == null:
			continue
		t.eq([d.cell_count(), d.weight, d.rarity, d.description], want[id] + [3, ""], "%s 格数、重量、紫、说明空" % id)
		t.check(d.is_no_random_source() and not cands.has(id), "%s 搜不出来" % id)
		t.check(not used.contains(String(id)), "%s 没写进敌人、套装、摊位、奖励池" % id)
	for chapter: StringName in HOME:
		var c := load("res://data/chapters/%s.tres" % chapter) as ChapterDef
		t.eq(c.map_drops.get(String(HOME[chapter])), {"elite": 0.08, "core": 0.3}, "%s 掉 %s：精英 8%%、首领 30%%" % [chapter, HOME[chapter]])
#endregion


#region 断弦
static func run_string(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 断弦：耐力不够照样出手，差几点扣几点生命；不算受伤；不会把自己扣死")
	var db := _db()
	var board := _board()
	var sword := _put(board, db, &"greatsword", Vector2i(0, 0))
	_put(board, db, &"snapped_string", Vector2i(0, 0))
	var other := _put(board, db, &"greatsword", Vector2i(5, 0))
	var spec := _spec(board, 100.0, 12.0)
	t.eq(spec.breakers.get("snapped"), {sword.uid: true}, "只管贴着的那一把，另一把（%d）不管" % other.uid)
	board.remove(other.uid)
	spec = _spec(board, 100.0, 12.0)
	var r := _fight(spec, _dummy(), 60.0)
	var paid := _effect(r, "snapped_string")
	var fired := _count(r, BattleEvent.ITEM_FIRED, 0)
	t.check(paid.size() > 3 and fired == paid.size() + 1, "第一下付耐力，之后每一下都付血（出手 %d，付血 %d）" % [fired, paid.size()])
	t.eq(_count(r, BattleEvent.DAMAGE, 0), 0, "不是伤害：没有受伤事件")
	var hp := StatMath.from_float(100.0)
	for e in paid:
		hp -= e.get_int(&"fp")
	t.check(hp > 0 and hp <= paid[0].get_int(&"fp"), "停在付不起的地方，还活着（剩 %.1f）" % StatMath.to_float(hp))
	t.eq(r.winner, -1 if r.winner != 0 else 0, "没有死在自己手上")
	var bare := _board()
	_put(bare, db, &"greatsword", Vector2i(1, 0))
	t.eq(_count(_fight(_spec(bare, 100.0, 12.0), _dummy(), 60.0), BattleEvent.ITEM_FIRED, 0), 1, "没有断弦：耐力空了就停手")
	var texts := BattleNarrator.lines(r, ["我", "敌"], [{sword.uid: "双手剑"}, {}]).map(func(l: Dictionary) -> String: return BattleNarrator.plain(l))
	t.check(texts.any(func(s: String) -> bool: return s.contains("双手剑") and s.contains("断弦") and s.contains("12 点生命")), "战记写明是谁、付了几点生命")
	var two := _board()
	_put(two, db, &"snapped_string", Vector2i(0, 0))
	_put(two, db, &"greatsword", Vector2i(0, 0))
	_put(two, db, &"snapped_string", Vector2i(3, 0))
	_put(two, db, &"greatsword", Vector2i(3, 0))
	t.eq((_spec(two).breakers["snapped"] as Dictionary).size(), 1, "带两件：只有一件起作用")


static func run_string_codec(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 战斗输入写出再读回，四件的效果还在；没带的局不写这一项")
	var db := _db()
	var board := _board()
	var rules: Array[AbilityRule] = []
	_put(board, db, &"greatsword", Vector2i(0, 0))
	t.check(not BattleInputCodec.encode(_spec(board), rules, {}).has("breakers"), "没带：不写")
	_put(board, db, &"snapped_string", Vector2i(0, 0))
	var spec := _spec(board)
	spec.breakers["heavy_pct"] = 6
	var rt := CombatantRuntime.from_spec(spec, 0)
	t.eq(rt.breakers, spec.breakers, "开战拿到同一份")
	var index := {}
	var d := BattleInputCodec.encode(spec, rules, index)
	t.eq(BattleInputCodec.decode(d, rules).breakers, spec.breakers, "写出再读回一样")
#endregion


#region 搭桥镜
static func run_mirror(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 搭桥镜：贴着它的两件算相邻，过滤照查，军功牌不算，拿走立刻没有，同名第二件不搭")
	var db := _db()
	var board := _board()
	# 磨刀石竖在 (0,0)-(0,1)，镜子竖在 (1,0)-(1,2)，双手剑的剑身在 (2,0)-(2,3)
	var stone := _put(board, db, &"whetstone", Vector2i(0, 0))
	var sword := _put(board, db, &"greatsword", Vector2i(1, 0))
	var charm := _put(board, db, &"warding_charm", Vector2i(0, 2))
	t.eq(_dmg(_spec(board), sword), 29.0, "没有镜子：隔着一列，不吃磨刀石")
	var mirror := _put(board, db, &"bridge_mirror", Vector2i(1, 0))
	var spec := _spec(board)
	t.eq(_dmg(spec, sword), 30.0, "有镜子：29 + 1")
	t.eq(spec.item_of(stone.uid).linked_uids, [sword.uid] as Array[int], "护身符（%d）也贴着镜子，不是武器照样不连" % charm.uid)
	t.eq(RuleBreakers.bridge_links(board), [[stone.uid, sword.uid, "grant"]], "界面拿到的也只有这一条")
	board.remove(mirror.uid)
	t.eq(_dmg(_spec(board), sword), 29.0, "拿走镜子立刻恢复")

	var medal := _board()
	_put(medal, db, &"legion_phalera", Vector2i(0, 0))
	var s2 := _put(medal, db, &"greatsword", Vector2i(1, 0))
	var before := _dmg(_spec(medal), s2)
	_put(medal, db, &"bridge_mirror", Vector2i(1, 0))
	t.eq(_dmg(_spec(medal), s2), before, "授勋位不受影响")
	t.eq(RuleBreakers.bridge_links(medal), [], "界面也不画")

	# 第二面镜子不搭，也不隔着镜子传
	var chain := _board()
	var m1 := _put(chain, db, &"bridge_mirror", Vector2i(1, 0))
	_put(chain, db, &"whetstone", Vector2i(0, 0))
	_put(chain, db, &"bridge_mirror", Vector2i(2, 0))
	var s3 := _put(chain, db, &"greatsword", Vector2i(2, 0))
	t.eq(RuleBreakers.active(chain, &"bridge_mirror"), m1, "起作用的是先拿到的那面")
	t.eq(_dmg(_spec(chain), s3), 29.0, "两面镜子不连成一座桥")


static func run_mirror_partial(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 搭桥镜：只标几格的道具（指定方向、宠物伙伴格）全部不受影响")
	var db := _db()
	var ring := []
	for id: StringName in db.all_ids():
		var d := db.get_def(id)
		if d.adjacency == null or not (d.adjacency.has_grant() or d.adjacency.has_receive()):
			continue
		if RuleBreakers.is_all_round(d, 0, d.adjacency.grant_cells) or RuleBreakers.is_all_round(d, 0, d.adjacency.receive_cells):
			ring.append(String(id))
		for rot in 4:
			t.eq(RuleBreakers.is_all_round(d, rot, d.adjacency.grant_cells), RuleBreakers.is_all_round(d, 0, d.adjacency.grant_cells), "%s 转 %d 判断不变" % [id, rot])
	ring.sort()
	t.check(ring.has("whetstone") and ring.size() >= 7, "写着相邻的：%s" % ", ".join(ring))
	t.check(not ring.has("legion_phalera"), "军功牌不在里面")


static func run_mirror_view(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 搭桥镜：放下之前就看得到新连上的；拿着镜子、拿着磨刀石都行")
	var db := _db()
	var board := _board()
	var stone := _put(board, db, &"whetstone", Vector2i(0, 0))
	var sword := _put(board, db, &"greatsword", Vector2i(1, 0))
	var mirror := db.get_def(&"bridge_mirror")
	t.eq(RuleBreakers.bridge_links(board, mirror, 0, Vector2i(1, 0)), [[stone.uid, sword.uid, "grant"]], "拿着镜子")
	var v := DM._view(board, Vector2.ZERO)
	v.set_held(mirror, 0)
	v.set_preview(mirror.cells_rotated(0), Vector2i(1, 0), true)
	t.check(v.preview_markers().has([Vector2i(1, 4), "grant", true]), "预览在双手剑上点亮增益")
	v.free()
	board.remove(stone.uid)
	_put(board, db, &"bridge_mirror", Vector2i(1, 0))
	t.eq(RuleBreakers.bridge_links(board, stone.def, 0, Vector2i(0, 0)), [[-1, sword.uid, "grant"]], "拿着磨刀石往镜子边放")
	t.eq(RuleBreakers.bridge_links(board, stone.def, 0, Vector2i(6, 0)), [], "不贴镜子就没有")
#endregion


#region 空心环
static func run_ring(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 空心环：正中那件结算两次，次数只扣一次，战记两条；第二次不引连锁；别的格不受影响")
	var db := _db()
	var got := {}
	for on: bool in [false, true]:
		var board := _board()
		if on:
			_put(board, db, &"hollow_ring", Vector2i(0, 0))
		var salve := _put(board, db, &"salve", Vector2i(1, 1))
		var spec := _spec(board, 200.0)
		t.eq(int(spec.breakers.get("hollow", 0)), salve.uid if on else 0, "环心认对")
		var foe := _board()
		_put(foe, db, &"greatsword", Vector2i(0, 0))
		var r := _fight(spec, _spec(foe, 100000.0, 500.0), 60.0)
		var heals := 0
		for raw in r.log:
			var e := raw as BattleEvent
			if e.name == BattleEvent.RESOURCE_CHANGED and e.side == 0 and e.get_name(&"reason") == BattleEvent.REASON_HEAL:
				heals += 1
		got[on] = [_count(r, BattleEvent.ITEM_FIRED, 0), heals, _effect(r, "hollow_ring").size()]
	t.eq(got[false], [1, 1, 0], "没有环：药膏 1 次机会治 1 次")
	t.eq(got[true], [1, 2, 1], "在环心：还是 1 次机会，治 2 次，记 1 条再结算")

	var vb := _board()
	_put(vb, db, &"hollow_ring", Vector2i(0, 0))
	_put(vb, db, &"poison_vial", Vector2i(1, 1))
	var one := _board()
	_put(one, db, &"poison_vial", Vector2i(1, 1))
	t.eq([_poison(_fight(_spec(one), _dummy(), 7.0)), _poison(_fight(_spec(vb), _dummy(), 7.0))], [1, 2], "毒瓶到点一次上两回毒")
	# 毒腺听「施加中毒」：第二次不引它
	var links := []
	for b: GridInventory in [one, vb]:
		_put(b, db, &"viper_gland", Vector2i(5, 1))
		links.append(_fired_by(_fight(_spec(b), _dummy(), 7.0), b, &"viper_gland"))
	t.check(links[0] > 0 and links[0] == links[1], "第二次不引连锁（毒腺各触发 %s 次）" % str(links))


static func _poison(r: BattleResult) -> int:
	var n := 0
	for raw in r.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.STATUS_STACKED and e.side == 1 and e.get_name(&"buff") == &"poison":
			n = maxi(n, e.get_int(&"stacks"))
	return n


static func _fired_by(r: BattleResult, board: GridInventory, id: StringName) -> int:
	var n := 0
	for raw in r.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.ITEM_FIRED and e.side == 0 and board.get_item(e.get_int(&"uid")).def.id == id:
			n += 1
	return n
#endregion


#region 逆秤
static func _scaled(times: float, on: bool) -> Array:
	var c := CS._content()
	var ch: CharacterDef = CS._character(c, &"marcus")
	var s := CS._start(c, ch)
	s.encumbrance = load("res://data/encumbrance_rules/standard.tres")
	s.board = GridInventory.new(Vector2i(8, 6), 0, false)
	var sword := _put(s.board, c.items, &"greatsword", Vector2i(2, 0))
	var scale := _put(s.board, c.items, &"false_scale" if on else &"whetstone", Vector2i(7, 0))
	var target := ceili(s.carry_capacity() * times)
	scale.state[ItemInstance.WEIGHT_ADD_KEY] = maxi(0, target - s.carry_weight())
	return [s, sword]


static func run_scale(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 逆秤：超重不减耐力回复，每超 10% 直接伤害 +3%；走路照旧变慢")
	t.eq([RuleBreakers.heavy_pct(20, 20), RuleBreakers.heavy_pct(21, 20), RuleBreakers.heavy_pct(22, 20), RuleBreakers.heavy_pct(46, 20), RuleBreakers.heavy_pct(100, 20)],
		[0, 0, 3, 39, 120], "满 10% 一档，不封顶")
	var light: Array = _scaled(0.0, true)
	var free_regen := _regen((light[0] as RunState).compile_player(true))
	t.check(not (light[0] as RunState).compile_player(true).breakers.has("heavy_pct"), "没超重不加")
	var on: Array = _scaled(2.3, true)
	var off: Array = _scaled(2.3, false)
	var s: RunState = on[0]
	var o: RunState = off[0]
	t.eq([s.encumbrance_level(), o.encumbrance_level()], [3, 3], "都是最重一档")
	t.eq(_regen(s.compile_player(true)), free_regen, "带着：回耐和没超重一样")
	t.check(_regen(o.compile_player(true)) < free_regen, "没带：回耐被压低")
	t.eq(int(s.compile_player(true).breakers.get("heavy_pct", 0)), RuleBreakers.heavy_pct(s.carry_weight(), s.carry_capacity()), "加成按开战负重")
	t.check(int(s.compile_player(true).breakers.get("heavy_pct", 0)) >= 39, "2.3 倍负重至少 +39%")
	s.refresh_encumbrance()
	t.eq(s.travel.action_cost_mult, 2, "寸步难行照旧两倍行动点")
	var board := _board()
	_put(board, _db(), &"greatsword", Vector2i(0, 0))
	var plain := _spec(board)
	var heavy := _spec(board)
	heavy.breakers["heavy_pct"] = 30
	var a := _first_hit(_fight(plain, _dummy(), 5.0))
	var b := _first_hit(_fight(heavy, _dummy(), 5.0))
	t.check(a > 0 and absf(float(b) / float(a) - 1.3) < 0.02, "一下从 %.1f 变 %.1f" % [StatMath.to_float(a), StatMath.to_float(b)])
	t.eq(_effect(_fight(heavy, _dummy(), 5.0), "false_scale").size(), 1, "开战记一条")
	for r: RunState in [light[0], s, o]:
		r.dispose()


static func _regen(spec: CombatantSpec) -> int:
	return spec.baseline.total_of(BattleStats.REGEN_STAMINA)


static func _first_hit(r: BattleResult) -> int:
	for raw in r.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			return e.get_int(&"amount")
	return 0
#endregion


#region 掉落与说明
static func run_drops(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 掉落：掷中就和战利品一起掉，掷不中没有；别的掉落不变")
	var c := CS._content()
	var got := {}
	for chance: float in [0.0, 1.0]:
		var run := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [] as Array[StringName])
		run.events.map_drops = {"snapped_string": {"elite": 0.0, "core": chance}}
		var node: MapNode = null
		for id in run.map.node_ids():
			if run.map.get_node(id).type == &"core":
				node = run.map.get_node(id)
		var ids: Array = []
		run.events.loot_ready.connect(func(_n: MapNode, corpse: GridInventory) -> void:
			for inst: ItemInstance in corpse.items():
				ids.append(String(inst.def.id)))
		run.events._settle_won(node, &"core", node.content, null, true)
		t.eq(run.events.map_drop_ids(node, &"elite"), [] as Array[StringName], "精英按精英的概率")
		ids.sort()
		got[chance] = ids
		run.dispose()
	t.check(not got[0.0].has("snapped_string") and got[1.0].has("snapped_string"), "0 不掉，1 必掉")
	got[1.0].erase("snapped_string")
	t.eq(got[1.0], got[0.0], "其余掉落一件不差")
	var ev := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets, [] as Array[StringName])
	t.eq(ev.events.map_drops, c.chapter.map_drops, "开局带着这一章的表")
	var hits := 0
	ev.events.map_drops = {"snapped_string": {"core": 0.3}}
	for i in 2000:
		var n := MapNode.new()
		n.content_seed = i
		hits += ev.events.map_drop_ids(n, &"core").size()
	t.check(absf(hits / 2000.0 - 0.3) < 0.04, "两千个点掷中 %.1f%%" % (hits / 20.0))
	ev.dispose()


static func run_tips(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 悬浮窗：规则一行，摆好后写明管着谁，第二件写明不起作用；中英都有")
	var db := _db()
	var board := GridInventory.new(Vector2i(8, 6), 1, true)
	for at: Vector2i in [Vector2i(0, 0), Vector2i(3, 0)]:
		var bag := ItemInstance.create(db.get_def(&"cargo_rack"))
		t.check(board.place(bag, at, 0), "铺包")
	var cord := _put(board, db, &"snapped_string", Vector2i(0, 0), 1)
	var knife := _put(board, db, &"knife", Vector2i(0, 1), 1)
	t.check(cord != null and knife != null, "摆上")
	if cord == null or knife == null:
		return
	var lines := RuleBreakers.tip_lines(cord, board)
	t.check(lines.size() == 2 and lines[1].contains(Names.of_item(knife)), "写明管着匕首：%s" % str(lines))
	var spare := _put(board, db, &"snapped_string", Vector2i(3, 0), 1)
	t.check(spare != null and RuleBreakers.tip_lines(spare, board)[1].contains(UiText.t("tip.breaker_spare")), "第二件写明不起作用")
	var was := UiText.lang
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for id in RuleBreakers.IDS:
			var inst := ItemInstance.create(db.get_def(id))
			for l in RuleBreakers.tip_lines(inst, null):
				t.check(l != "" and not l.contains("tip.") and not l.contains("%%"), "%s %s：%s" % [lang, id, l])
	UiText.lang = was
#endregion


#region 有它和没有它
static func _versus(board: GridInventory, foe_hp: float, hp: float = 160.0) -> BattleResult:
	var fb := _board()
	_put(fb, _db(), &"greatsword", Vector2i(0, 0))
	return _fight(_spec(board, hp, 24.0, 1.0), _spec(fb, foe_hp, 60.0, 2.0), 120.0)


static func run_compare(t: TestCase) -> void:
	t.begin("UNIQUE-01 · 有它和没有它各打一场：合适的摆法更早赢，不合适的没有白送的好处")
	var db := _db()
	# 断弦：贴着双手剑 / 贴着护身符（白占三格）
	var rows := {}
	for k: String in ["none", "good", "bad"]:
		var b := _board()
		_put(b, db, &"greatsword", Vector2i(0, 0))
		if k == "good":
			_put(b, db, &"snapped_string", Vector2i(0, 0))
		elif k == "bad":
			_put(b, db, &"snapped_string", Vector2i(6, 0))
		rows[k] = _dealt(_versus(b, 5000.0))
	t.check(rows["good"] > rows["none"] and rows["bad"] == rows["none"], "断弦打出的伤害：没有 %d，贴着 %d，没贴 %d" % [rows["none"], rows["good"], rows["bad"]])
	# 断弦的代价：血换来的
	var pay := _board()
	_put(pay, db, &"greatsword", Vector2i(0, 0))
	_put(pay, db, &"snapped_string", Vector2i(0, 0))
	var bare := _board()
	_put(bare, db, &"greatsword", Vector2i(0, 0))
	t.check(_versus(pay, 5000.0).duration < _versus(bare, 5000.0).duration, "打不完的强敌：付血的一方更早倒下")
	# 搭桥镜：桥两头是磨刀石和武器 / 两头没有可连的
	for k: String in ["none", "good", "bad"]:
		var b := _board()
		var s := _put(b, db, &"greatsword", Vector2i(1, 0))
		_put(b, db, &"warding_charm" if k == "bad" else &"whetstone", Vector2i(0, 0))
		if k != "none":
			_put(b, db, &"bridge_mirror", Vector2i(1, 0))
		rows[k] = _dmg(_spec(b), s)
	t.eq([rows["none"], rows["good"], rows["bad"]], [29.0, 30.0, 29.0], "搭桥镜：没有、搭上、两头没得连")
	# 空心环：环心放毒瓶 / 空着
	for k: String in ["none", "good", "bad"]:
		var b := _board()
		_put(b, db, &"poison_vial", Vector2i(1, 1) if k != "bad" else Vector2i(4, 1))
		if k != "none":
			_put(b, db, &"hollow_ring", Vector2i(0, 0))
		rows[k] = _poison(_fight(_spec(b), _dummy(), 7.0))
	t.eq([rows["none"], rows["good"], rows["bad"]], [1, 2, 1], "空心环：没有、环心有、环心空")
	# 逆秤：超重 / 没超重（只多占两格和 10 点重量）
	var over: RunState = _scaled(2.3, true)[0]
	var over_off: RunState = _scaled(2.3, false)[0]
	var slim: RunState = _scaled(0.0, true)[0]
	var slim_off: RunState = _scaled(0.0, false)[0]
	var d := func(s: RunState) -> int: return _dealt(_fight(s.compile_player(true), _dummy(), 60.0))
	t.check(d.call(over) > d.call(over_off), "逆秤超重：%d > %d" % [d.call(over), d.call(over_off)])
	t.eq(d.call(slim), d.call(slim_off), "逆秤没超重：一样")
	for r: RunState in [over, over_off, slim, slim_off]:
		r.dispose()


static func _dealt(r: BattleResult) -> int:
	var n := 0
	for raw in r.log:
		var e := raw as BattleEvent
		if e.name == BattleEvent.DAMAGE and e.side == 1:
			n += e.get_int(&"amount")
	return roundi(StatMath.to_float(n))
#endregion
