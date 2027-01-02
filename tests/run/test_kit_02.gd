## KIT-02（docs/plans/2026-12-15-faction-kits.md）：测距轮、足印拓板、分光镜、抄经夹。
## 步数只算带着时徒步头一回到的新点；换同款不重置；看过的类别走上去就是它；拓印只用图上真有的野兽点；
## 分光镜挪开立即还原、不动冷却；抄经夹照扣重选次数；整局存读一致；用不上的不进随机池
extends RefCounted

const Grid := preload("res://core/run/star_grid.gd")
const K1 := preload("res://tests/run/test_kit_01.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "kit_02"


static func _begin(t: TestCase, tag: String) -> RunState:
	var got: Array = K1._start(t, PREFIX + tag)
	return got[1] if not got.is_empty() else null


static func _walk(run: RunState, id: int, kind: StringName = MoveIntent.STEP, fresh := true) -> void:
	KitModule.of(run).tools.on_moved(MoveIntent._make(kind, run.travel.current_id, id, 1), fresh)


## 把 [param id] 改成还没揭开的随机点
static func _veil(run: RunState, id: int) -> MapNode:
	var n := run.map.get_node(id)
	n.type = &"random"
	n.state = MapNode.State.UNVISITED
	n.content = {}
	return n


static func _beast(run: RunState, id: int, beast: StringName) -> MapNode:
	var n := run.map.get_node(id)
	n.type = &"battle"
	n.state = MapNode.State.UNVISITED
	n.content = {"enemy": String(beast)}
	return n


static func _reload(run: RunState) -> RunState:
	return RunSave.from_text(RunSave.to_text(run), run.items, run.enemies, run.sets)


static func run_wheel(t: TestCase) -> void:
	for tier: int in [2, 3, 4]:
		t.begin("KIT-02 测距轮 档 %d：步数、次数、看类别、走上去一致、存读" % tier)
		var run := _begin(t, "_w%d" % tier)
		if run == null:
			return
		var tools := KitModule.of(run).tools
		var near: Array = run.map.neighbors(run.travel.current_id)
		for id: int in near:
			_veil(run, id)
		for i in 5:
			_walk(run, near[0])
		t.eq(tools.wheel_steps, 0, "没带着不算步数")
		var wheel := K1._put(run, StringName("survey_wheel_%d" % tier))
		var need: int = 4 if tier == 2 else 3
		_walk(run, near[0], MoveIntent.TELEPORT)
		_walk(run, near[0], MoveIntent.STEP, false)
		t.eq(tools.wheel_steps, 0, "传送、走回头路不算")
		for i in need - 1:
			_walk(run, near[0])
		t.eq(tools.wheel_why(), "kit.wheel_steps", "差一步不能用")
		run.board.remove(wheel.uid)
		K1._put(run, StringName("survey_wheel_%d" % tier))
		t.eq(tools.wheel_steps, need - 1, "换同款不重置步数")
		_walk(run, near[0])
		t.eq(tools.wheel_why(), "", "够了 %d 步" % need)
		t.eq(tools.sight(-5), &"", "不相邻的看不了")
		t.eq(tools.wheel_used, 0, "没看成不扣次数")
		var node := run.map.get_node(near[0])
		var type := tools.sight(near[0])
		t.check(type != &"" and type != &"random", "看到类别：%s" % type)
		t.check(not node.content.has("enemy") and not node.content.has("resolved_type"), "只知道类别，里面的东西没造出来")
		t.check(String(tools.marks().get(near[0], "")).begins_with("确定："), "地图上写「确定」：%s" % tools.marks().get(near[0], ""))
		for i in 9:
			_walk(run, near[0])
		t.eq(tools.wheel_why() == "kit.used_up", tier < 4, "蓝、紫一局一次，金还有一次")
		if tier == 4 and near.size() > 1:
			t.check(tools.sight(near[1]) != &"", "金档第二次")
			t.eq(tools.wheel_why(), "kit.used_up", "金档共两次")
		var back := _reload(run)
		t.not_null(back, "整局存读")
		if back != null:
			var bt := KitModule.of(back).tools
			t.eq([bt.wheel_used, bt.wheel_steps, bt.marks()], [tools.wheel_used, tools.wheel_steps, tools.marks()], "次数、步数、标记读档不变")
			t.eq(back.events.reveal(back.map.get_node(near[0])), type, "读档后走上去就是看到的那一类")
			back.dispose()
		t.eq(run.events.reveal(node), type, "走上去就是看到的那一类")
		Support.cleanup(PREFIX + "_w%d" % tier)


static func run_plate(t: TestCase) -> void:
	for tier: int in [2, 3, 4]:
		t.begin("KIT-02 足印拓板 档 %d：只用真踪迹、真假候选、排除、次数、存读" % tier)
		var run := _begin(t, "_p%d" % tier)
		if run == null:
			return
		var tools := KitModule.of(run).tools
		var here := run.travel.current_id
		var dist := MapNavigator.distance_map(run.map, here)
		for raw in dist:     # 先清空附近：都是走不出野兽的搜索点
			var n := run.map.get_node(int(raw))
			if int(raw) != here:
				n.type = &"search"
				n.content = {}
		K1._put(run, StringName("track_plate_%d" % tier))
		t.eq(tools.plate_why(), "kit.plate_no_track", "脚下没有踪迹")
		_beast(run, here, &"flame_wolf")
		tools.on_battle(run.map.get_node(here), false)
		t.eq(tools.plate_why(), "kit.plate_no_track", "打输了不算")
		tools.on_battle(run.map.get_node(here), true)
		t.eq(tools.plate_why(), "kit.plate_none", "附近没有野兽：说没有踪迹")
		t.eq(tools.rub(), -1, "不给假方向")
		t.eq(tools.rubbed.size(), 0, "也不扣次数")
		var spots: Array[int] = []
		for raw in dist:
			if int(dist[raw]) in [1, 2, 3]:
				spots.append(int(raw))
		t.check(spots.size() >= 3, "附近至少三个点")
		if spots.size() < 3:
			return
		_beast(run, spots[0], &"tusk_boar")
		# 只有一处
		var alone := _reload(run)
		var at_ := KitModule.of(alone).tools
		t.eq(at_.rub(), spots[0], "只有一处就是它")
		t.check(bool(at_.footprints[str(spots[0])]["sure"]), "写「确定」")
		t.eq(int(at_.footprints[str(spots[0])]["hide"]) >= 0, tier >= 3, "紫、金说有没有兽材，蓝不说")
		alone.dispose()
		# 混进两处看不透、其实不是战斗的点
		var decoys: Array[int] = []
		for id in spots.slice(1):
			var n := _veil(run, id)
			n.content_seed = 1
			while run.events.peek(n, false) == &"battle":
				n.content_seed += 1
			decoys.append(id)
			if decoys.size() == 2:
				break
		var got := tools.rub()
		t.check(got == spots[0] or decoys.has(got), "标出的点在候选里")
		var ruled := tools.footprints.keys().filter(func(k: String) -> bool: return not bool(tools.footprints[k]["beast"]))
		t.eq(ruled.size(), 0 if tier == 2 else 1, "蓝不排除，紫、金先排除一处")
		for k: String in ruled:
			t.check(run.events.reveal(run.map.get_node(int(k))) != &"battle", "说没有野兽的点揭开真不是战斗")
		if decoys.has(got):
			t.check(not bool(tools.footprints[str(got)]["sure"]), "标错了的只写「可能」")
		t.check(tools.plate_why() != "", "同一个点不能再拓")
		var far := decoys[1] if got != decoys[1] else decoys[0]
		var seen := tools.marks()
		run.travel.current_id = far
		_beast(run, far, &"flame_wolf")
		tools.on_battle(run.map.get_node(far), true)
		t.eq(tools.plate_why(), "kit.plate_same" if tier == 4 else "kit.used_up", "金档第二次要换一种野兽，蓝、紫没有第二次")
		if tier == 4:
			tools.tracks[str(far)] = "frost_mane"
			_beast(run, here, &"tusk_boar")
			t.check(["", "kit.plate_none"].has(tools.plate_why()), "换一种野兽就行：%s" % tools.plate_why())
		var back := _reload(run)
		t.not_null(back, "整局存读")
		if back != null:
			var bt := KitModule.of(back).tools
			t.eq([bt.footprints, bt.rubbed, bt.tracks], [tools.footprints, tools.rubbed, tools.tracks], "标记和次数读档不变")
			back.dispose()
		t.check(not seen.is_empty(), "地图上有标记")
		Support.cleanup(PREFIX + "_p%d" % tier)


static func _star_run(c: Dictionary) -> RunState:
	var who := CharacterDef.new()     # 只随身带经尺
	who.loan_kit = [{"id": "bag_star_ruler", "x": 0, "y": 0}] as Array[Dictionary]
	var layout := [{"id": "whetstone", "origin": [0, 0]}]
	var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], who, layout)
	s.pick_spawn(s.map.entry_ids[0])
	return s


static func _armor(s: RunState) -> float:
	var enemy := BattleCompiler.compile(null, CompileInput.of(CombatantBaseline.with_hp(100)))
	return BattleSim.run(s.compile_player(), enemy, RandomNumberGenerator.new(), 1.0).initial.sides[0].resources.get("armor", [0])[0]


static func run_prism(t: TestCase) -> void:
	t.begin("KIT-02 分光镜：没带星轨仪不进池；挨着晶石改属性、接成地地线、挪开还原、一局一枚、不动冷却、存读")
	var c = TestSupport.load_content()
	var plain := _begin(t, "_r0")
	if plain != null:
		t.check(not plain.items.ids().has(&"split_prism_4"), "没带星轨仪：不进商店和掉落")
		t.eq(KitModule.of(plain).tip_line(ItemInstance.create(plain.items.get_def(&"split_prism_2"))), TipTone.dark(UiText.t("kit.prism_no_star")), "带着的写明原因")
		plain.dispose()
	var s := _star_run({"chapter": c.chapter, "items": c.items, "enemies": c.enemies, "sets": c.sets})
	var tools := KitModule.of(s).tools
	for id: StringName in [&"split_prism_2", &"split_prism_3", &"split_prism_4"]:
		t.check(s.items.ids().has(id), "带着星轨仪：%s 能掉落" % id)
	var crystal := ItemInstance.create(s.items.get_def(&"fire_crystal"))
	var at := Vector2i(-1, -1)
	for x in range(1, 4):
		if s.board.place(crystal, Vector2i(x, 0)):
			at = Vector2i(x, 0)
			break
	t.check(at.x >= 0 and tools.prism_lane(crystal) == 0, "火晶放上星轨那条线（%s）" % at)
	var base := _armor(s)
	t.eq(tools.prism_options(crystal), [] as Array[String], "旁边没有分光镜：没有选项")
	var want := {2: ["B"], 3: ["B", "D"], 4: ["B", "D", "A"]}
	var prism: ItemInstance = null
	for tier: int in [2, 3, 4]:
		if prism != null:
			s.board.remove(prism.uid)
		prism = ItemInstance.create(s.items.get_def(StringName("split_prism_%d" % tier)))
		var put := false
		for spot in [Vector2i(at.x, 1), Vector2i(at.x + 1, 0), Vector2i(at.x + 1, 1), Vector2i(at.x - 1, 1), Vector2i(at.x, 2)]:
			for rot in [0, 1]:
				if not put and s.board.place(prism, spot, rot):
					put = KitModule.neighbors_of(s.board, crystal).has(prism.uid)
					if not put:
						s.board.remove(prism.uid)
		t.check(put, "分光镜挨着火晶")
		t.eq(tools.prism_options(crystal), Array(want[tier], TYPE_STRING, &"", null), "档 %d 能改成 %s（不列原来的火）" % [tier, want[tier]])
	t.check(not tools.set_prism(crystal, "C"), "不能改成原来的")
	t.check(tools.set_prism(crystal, "A"), "改成地")
	var lit := _armor(s)
	t.check(lit > base, "接成地地线：开战护甲 %s → %s" % [base, lit])
	t.eq(s.star_core.distance._last_ids[0], "", "只是预估，没有写进冷却")
	var second := ItemInstance.create(s.items.get_def(&"ice_crystal"))
	t.eq(tools.prism_options(second), [] as Array[String], "一局只指定一枚")
	var back := _reload(s)
	t.not_null(back, "整局存读")
	if back != null:
		t.eq(_armor(back), lit, "读档后照样生效")
		back.dispose()
	var spot_: Vector2i = prism.origin
	var rot_: int = prism.rotation
	s.board.remove(prism.uid)
	t.eq(_armor(s), base, "拿开分光镜立即还原")
	t.eq(tools.tip_line(crystal), TipTone.dark(UiText.t("kit.prism_away") % UiText.t("kit.star_C")), "悬停写还是火")
	t.check(s.board.place(prism, spot_, rot_), "放回去")
	t.eq(_armor(s), lit, "放回去照旧，不用再指定")
	s.dispose()


static func run_prism_plates(t: TestCase) -> void:
	t.begin("KIT-02 分光镜：占星师的星轨仪和经尺都认，拿开就还原")
	var c := TestSupport.load_content()
	var stars := load("res://data/characters/astrologer.tres") as CharacterDef
	var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], stars, [])
	s.pick_spawn(s.map.entry_ids[0])
	var plates := StarColumns.plates(s)
	t.eq(plates.map(func(p: ItemInstance) -> StringName: return p.def.id), [&"star_ruler", &"bag_star_ruler"], "两块盘")
	t.check(s.items.ids().has(&"split_prism_4"), "分光镜能掉落")
	var tools := KitModule.of(s).tools
	for plate in plates:
		var put: Array[ItemInstance] = []
		for row: Array in [[&"fire_crystal", Vector2i(0, 0)], [&"ice_crystal", Vector2i(2, 0)], [&"split_prism_4", Vector2i(0, 1)]]:
			var it := ItemInstance.create(s.items.get_def(row[0]))
			t.check(s.board.place(it, plate.origin + row[1], 1 if row[0] == &"split_prism_4" else 0), "%s 上放 %s" % [plate.def.id, row[0]])
			put.append(it)
		var text := func() -> String: return StarHint._plates(s).filter(func(p: Dictionary) -> bool: return p["bag"] == plate.uid).map(func(p: Dictionary) -> String:
			return Grid.read(s.board, p["bag"], "ruler", p["elements"], p["sealed"], p["recolor"])[0]["text"])[0]
		t.eq(text.call(), "CB", "%s：原来火水" % plate.def.id)
		t.check(tools.set_prism(put[0], "B"), "%s：火改成水" % plate.def.id)
		t.eq(text.call(), "BB", "%s：读成水水" % plate.def.id)
		t.check(StarLinesFill.laid_out(s).has("BB"), "%s：【细流】成形" % plate.def.id)
		s.board.remove(put[2].uid)
		t.eq(text.call(), "CB", "%s：拿开分光镜还原" % plate.def.id)
		for it in [put[0], put[1]]:
			s.board.remove(it.uid)
		tools.prism_uid = 0     # 一局只认一枚，换下一块盘重来
	s.dispose()


static func _offer(run: RunState) -> LevelModule:
	var lv := LevelModule.of(run)
	run.faith_rerolls = 4
	lv.gain(float(lv.rules().total_for(4)), LevelModule.SRC_BATTLE)
	while lv.current_pick().get("qual", false):
		lv.qual_done += 1
	lv.offer()
	return lv


static func run_folder(t: TestCase) -> void:
	for tier: int in [2, 3, 4]:
		t.begin("KIT-02 抄经夹 档 %d：留住一张、照扣重选、跨几次、换张、只限这一批、存读" % tier)
		var run := _begin(t, "_f%d" % tier)
		if run == null:
			return
		var kits := KitModule.of(run)
		var tools := kits.tools
		t.check(not run.items.ids().has(&"scripture_folder_2"), "没开重选：不进商店和掉落")
		var folder := K1._put(run, StringName("scripture_folder_%d" % tier))
		t.eq(kits.tip_line(folder), TipTone.dark(UiText.t("kit.folder_no_reroll")), "带着的写明原因")
		var lv := _offer(run)
		kits.install(run)
		t.check(run.items.ids().has(&"scripture_folder_2"), "开了重选：进池")
		t.check(tools.folder_open(lv), "这一批能夹")
		var first := lv.offer_ids.duplicate()
		var n := KitTools.plain_of(lv).size()
		t.check(tools.keep(lv, first[1]), "夹住第二张")
		t.check(lv.reroll(), "重选")
		t.eq(lv.rerolls_left(), 3, "照扣一次重选")
		t.eq(lv.offer_ids[1], first[1], "夹着的那张留在原位")
		t.eq(KitTools.plain_of(lv).size(), n, "张数不变")
		var uniq := {}
		for c in lv.offer_ids:
			uniq[c] = true
		t.eq(uniq.size(), lv.offer_ids.size(), "没有重样")
		t.check(lv.offer_ids[0] != first[0] or n > 2 and lv.offer_ids[2] != first[2], "别的换了")
		t.eq(tools.folder_open(lv), tier > 2, "蓝只夹一次，紫、金能跨第二次")
		t.check(not tools.can_keep(lv, "card_nope") and not (tier < 4 and tools.can_keep(lv, first[0])), "放弃的牌拿不回来")
		var back := _reload(run)
		t.not_null(back, "整局存读")
		if back != null:
			var bt := KitModule.of(back).tools
			t.eq([bt.folder_keep, bt.folder_rolls, bt.folder_done], [tools.folder_keep, tools.folder_rolls, tools.folder_done], "读档不变")
			back.dispose()
		var other := lv.offer_ids[0]
		t.eq(tools.keep(lv, other), tier == 4, "只有金档第二次前能换成眼前的另一张")
		var held: String = other if tier == 4 else first[1]
		var held_at := lv.offer_ids.find(held)
		t.check(lv.reroll(), "第二次重选")
		if tier > 2:
			t.eq(lv.offer_ids[held_at], held, "跨两次还在")
		t.check(not tools.folder_open(lv), "这一批夹满了")
		lv.pick(0)
		lv.offer()
		t.check(lv.plain_offer() and lv.rerolls_left() > 0, "下一批还能重选")
		t.check(not tools.folder_open(lv), "下一批不能再夹：一局一次")
		run.board.remove(folder.uid)
		K1._put(run, StringName("scripture_folder_%d" % tier))
		t.check(not tools.folder_open(lv), "换同款也不重发")
		Support.cleanup(PREFIX + "_f%d" % tier)
	t.begin("KIT-02 抄经夹：没夹就重选、没重选就选走，都不算用掉")
	var run2 := _begin(t, "_f0")
	if run2 == null:
		return
	K1._put(run2, &"scripture_folder_2")
	var tl := KitModule.of(run2).tools
	var lv2 := _offer(run2)
	lv2.reroll()
	t.check(tl.folder_open(lv2), "没夹就重选，不算用")
	tl.keep(lv2, lv2.offer_ids[0])
	tl.keep(lv2, lv2.offer_ids[0])
	t.eq(tl.kept(lv2), "", "再点一次松开")
	tl.keep(lv2, lv2.offer_ids[0])
	lv2.pick(0)
	lv2.offer()
	t.check(tl.folder_open(lv2) and tl.kept(lv2) == "", "夹了没重选就选走：下一批还能用")
	Support.cleanup(PREFIX + "_f0")
