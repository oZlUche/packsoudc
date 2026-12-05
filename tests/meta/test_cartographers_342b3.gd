## 342 B3 第一步：地图协会 —— 教程后第一次正式探索结算时来营地，首单《把路画回来》营地一步办完、+10、开材料倾向；
## 《两条回路》改给地图协会；三份后续剧情到 25。材料倾向只在普通搜索、只在材料类里重分权重（每档稀有度的和不变），
## 跟这一局的存档走（局内存档 v7）；作者 11-28：每局给三种倾向，开局第三屏地图列表下面挑一种或都不选；对口材料点每搜多一件
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const CS := preload("res://tests/run/test_character_setup.gd")
const Support := preload("res://tests/run/flow_support.gd")
const PREFIX := "carto_342b3"
const REDRAW := &"cartographers_redraw"


static func _done(book: CommissionBook, ids: Array) -> void:
	for id in ids:
		book.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}


static func run_content(t: TestCase) -> void:
	t.begin("342 B3 · 地图协会：首单开材料倾向、+10、营地一步；《两条回路》+ 两份新剧情到 25，许可单要前两份")
	var f := Commissions.faction(&"cartographers")
	t.not_null(f, "有地图协会")
	if f == null:
		return
	t.eq(f.arrives, Commissions.ARRIVES_FIRST_RUN, "第一次正式探索结算时来")
	t.eq(Commissions.opener_of(&"bias").id, REDRAW, "材料倾向由《把路画回来》开")
	var d := Commissions.def(REDRAW)
	t.eq([d.reputation, d.stages[0].goal, d.stages[0].where], [10, &"camp_report", CommissionStage.CAMP], "首单 +10，营地办理")
	var chain := Commissions.of_faction(&"cartographers")
	var total := 0
	for c in chain:
		total += Commissions.reputation_of(c)
	t.eq(total, 25, "四份加起来 25")
	t.eq(chain.map(func(c: CommissionDef) -> String: return String(c.id)), ["cartographers_redraw", "legion_two_routes", "cartographers_verify_vein", "cartographers_permit"], "顺序")
	t.eq(Commissions.def(&"cartographers_permit").requires, [&"legion_two_routes", &"cartographers_verify_vein"] as Array[StringName], "许可单要两份后续")
	t.eq(f.permit, &"cartographers_permit", "许可单")
	t.check(Commissions.of_faction(&"legion").all(func(c: CommissionDef) -> bool: return c.id != &"legion_two_routes"), "后勤部队不再有《两条回路》")


static func run_arrival(t: TestCase) -> void:
	t.begin("342 B3 · 来营地：教程章、没走出起点的不算；第一次正式探索结算后列出来、首单自动接上、办理后开倾向")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	t.check(not Commissions.listed_factions().any(func(x: FactionDef) -> bool: return x.id == &"cartographers"), "一开始不列")
	f.sync_commissions()
	t.eq(book.state_of(REDRAW), "", "还没来：首单接不上")
	t.check(not f.bias_open(), "倾向没开")
	var s := f.begin_direct(c.chapter, 11)
	t.not_null(s, "开局")
	if s == null:
		Support.cleanup(PREFIX)
		return
	s.fail(&"time_out")     # 没走出起点就败退
	f._settle_run()
	t.check(not book.arrived.has("cartographers"), "空跑：不来")
	f.result = null
	f._settled = false
	var s2 := f.begin_direct(c.chapter, 12)
	if s2.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s2.map.entry_ids[0])
	var moves := s2.travel.available_moves()
	t.check(not moves.is_empty() and s2.travel.step_to(moves[0]), "走了一步")
	s2.fail(&"time_out")
	f._settle_run()
	t.eq(int(book.arrived.get("cartographers", -1)), f.meta.runs, "走过一步再败退：来了，记第几局")
	t.check(Commissions.listed_factions().any(func(x: FactionDef) -> bool: return x.id == &"cartographers"), "列出来了")
	f.sync_commissions()
	t.eq(book.state_of(REDRAW), CommissionBook.TAKEN, "首单自动接上")
	t.eq(book.state_of(&"legion_two_routes"), "", "后续要熟面")
	var got := f.report_commission(REDRAW)
	t.check(bool(got["done"]), "营地办理：办成")
	t.eq(book.rep_of(&"cartographers"), 10, "+10 到熟面")
	t.check(f.bias_open(), "材料倾向开了")
	t.eq(book.state_of(&"legion_two_routes"), CommissionBook.TAKEN, "熟面：《两条回路》自动接上")
	t.eq(book.state_of(&"cartographers_verify_vein"), CommissionBook.TAKEN, "《核实矿脉》自动接上")
	var back := MetaState.from_dict(f.meta.to_dict(), c.items, GameFlow.load_meta_rules())
	t.check(back != null and back.commissions.arrived == book.arrived, "存档往返：到的那一局还在")
	Support.cleanup(PREFIX)


static func run_old_save(t: TestCase) -> void:
	t.begin("342 B3 · 老档：设施照开，但材料倾向也要办成首单；切片没有倾向")
	var f := W178._flow()
	t.check(f.facility_open(&"smithy"), "老档铁匠铺照开")
	t.check(not f.facility_open(&"bias"), "老档倾向没开")
	f.meta.commissions.grants["bias"] = true
	t.check(f.facility_open(&"bias"), "办成后开")
	f.profile = SliceProfile.SLICE
	t.check(not f.facility_open(&"bias"), "切片没有")
	W178._cleanup()


static func _material_sums(cands: Array[StringName], w: Array[float], items: ItemDatabase) -> Dictionary:
	var out := {}
	for j in cands.size():
		var d := items.get_def(cands[j])
		if SearchSession.is_material(d):
			out[d.rarity] = float(out.get(d.rarity, 0.0)) + w[j]
	return out


static func run_weights(t: TestCase) -> void:
	t.begin("342 B3 · 倾向的权重：目标系相对乘 MULT；每档稀有度的材料总和、非材料的权重都不变；材料点的抽法本身不变（多给的那件在会话里）")
	var items := ItemDatabase.new()
	items.load_dir()
	var c := TestSupport.load_content("free_mode")
	var rules: SearchRules = (ContentPaths.load_asset("node_rules", String(c.chapter.node_rules)) as NodeRules).search
	var cands := SearchSession.candidates(rules, items)
	var base: Array[float] = []
	for id in cands:
		base.append(rules.rarity_weight(items.get_def(id).rarity, 0.5, 0))
	var w: Array[float] = base.duplicate()
	MaterialBias.apply(cands, w, items, MaterialBias.tags_of(&"mine"), MaterialBias.MULT)
	var a := _material_sums(cands, base, items)
	var b := _material_sums(cands, w, items)
	var same := true
	for r in a:
		same = same and is_equal_approx(float(a[r]), float(b[r]))
	t.check(same, "每档稀有度的材料总权重不变")
	var ratio_ok := true
	var non_mat_ok := true
	var hit := -1
	var miss := -1
	for j in cands.size():
		var d := items.get_def(cands[j])
		if not SearchSession.is_material(d):
			non_mat_ok = non_mat_ok and is_equal_approx(base[j], w[j])
		elif d.rarity == 1:
			if MaterialBias.is_target(d, &"mine") and hit < 0:
				hit = j
			elif not MaterialBias.is_target(d, &"mine") and miss < 0:
				miss = j
	t.check(non_mat_ok, "非材料不动")
	t.check(hit >= 0 and miss >= 0, "同一档里有矿物也有别的材料")
	if hit >= 0 and miss >= 0:
		ratio_ok = is_equal_approx((w[hit] / w[miss]) / (base[hit] / base[miss]), MaterialBias.MULT)
	t.check(ratio_ok, "矿物相对别的材料 ×%.1f" % MaterialBias.MULT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var r1 := SearchSession.draw_items(rules, items, 0.5, 0, rng, -1, [] as Array[int], {}, [&"plant"], 0.25, MaterialBias.tags_of(&"mine"), 1.5)
	rng.seed = 5
	var r2 := SearchSession.draw_items(rules, items, 0.5, 0, rng, -1, [] as Array[int], {}, [&"plant"], 0.25)
	t.eq(r1, r2, "材料点（只出一类）：权重不受倾向影响")
	t.eq(MaterialBias.why_not(&"mine", rules, items), "", "自由模式：矿脉能选")
	t.eq(MaterialBias.why_not(&"runes", rules, items), "", "符文堆能选（魔晶石 + 碎晶 + 新晶石）")
	t.eq(MaterialBias.why_not(&"mine", null, items), MaterialBias.WHY_EMPTY, "没有规则：不能选")


## 作者 11-28：对口的材料点每搜一次多一件这一系的材料；不对口的、普通点不多给
static func run_node_extra(t: TestCase) -> void:
	t.begin("作者 11-28 · 材料倾向对口的材料点：每搜一次多给 NODE_EXTRA 件这一系的材料；不对口不多给")
	var items := ItemDatabase.new()
	items.load_dir()
	var c := TestSupport.load_content("free_mode")
	var nr := ContentPaths.load_asset("node_rules", String(c.chapter.node_rules)) as NodeRules
	var rules: SearchRules = nr.search
	t.check(MaterialBias.matches_kind(nr.search_kinds["grove"]["tags"], MaterialBias.tags_of(&"grove")), "林地倾向对口林地")
	t.check(not MaterialBias.matches_kind(nr.search_kinds["mine"]["tags"], MaterialBias.tags_of(&"grove")), "林地倾向不对口矿脉")
	var counts := {}
	for mode in ["none", "match", "miss"]:
		var node := MapNode.new()
		node.type = &"search"
		var rng := RandomNumberGenerator.new()
		rng.seed = 11
		var ss := SearchSession.new(node, rules, items, rng, 0.5)
		ss.only_tags = nr.search_kinds["mine"]["tags"]
		ss.other_share = 0.25
		ss.bias_mult = MaterialBias.MULT
		ss.bias_extra = MaterialBias.NODE_EXTRA
		ss.bias_tags = MaterialBias.tags_of(&"mine") if mode == "match" else (MaterialBias.tags_of(&"grove") if mode == "miss" else [])
		var res := ss.search()
		counts[mode] = (res.get("found", []) as Array).size()
		if mode == "match":
			var last := items.get_def(StringName(String((res["found"] as Array)[-1]))) if not (res.get("found", []) as Array).is_empty() else null
			t.check(last != null and MaterialBias.is_target(last, &"mine"), "多给的那件是矿物")
	t.eq(int(counts["match"]), int(counts["none"]) + MaterialBias.NODE_EXTRA, "对口：多 %d 件" % MaterialBias.NODE_EXTRA)
	t.eq(counts["miss"], counts["none"], "不对口：件数不变")


## 作者 12-05：挑了的那种材料点，生成地图时多放 EXTRA_NODES 处；别的种类不动；两章、几个种子都查
static func _kinds_of(g: MapGraph) -> Dictionary:
	var out := {}
	for id in g.node_ids():
		var k := String(g.get_node(id).content.get("search_kind", ""))
		if k != "":
			out[k] = int(out.get(k, 0)) + 1
	return out


static func run_lean_nodes(t: TestCase) -> void:
	t.begin("作者 12-05 · 材料倾向挑材料点种类：生成地图时这一种多放 EXTRA_NODES 处，别的种类不动，章节资产不改")
	var items := ItemDatabase.new()
	items.load_dir()
	var enemies := EnemyDatabase.new()
	enemies.load_all()
	var f := GameFlow.new()
	for ch_id in ["free_mode", "clockwork_hourglass"]:
		var ch := ContentPaths.load_asset("chapters", ch_id) as ChapterDef
		var kinds: Array = f.material_kinds(ch).keys()
		t.check(not kinds.is_empty(), "%s：说得出有哪几种材料点（%s）" % [ch_id, str(kinds)])
		var short := []
		for kind in kinds:
			for sd in [3, 7, 11, 19]:
				var plain := RunState.start(ch, sd, items, enemies)
				var leaned := RunState.start(ch, sd, items, enemies, null, [] as Array[StringName], {}, [] as Array[StringName], null, [], null, {}, &"", {}, 0, StringName(kind))
				if plain == null or leaned == null:
					short.append("%s 种子 %d 开不了" % [kind, sd])
					continue
				var a := _kinds_of(plain.map)
				var b := _kinds_of(leaned.map)
				for k in MaterialBias.DIRECTIONS:
					var want := int(a.get(String(k), 0)) + (MaterialBias.EXTRA_NODES if String(k) == String(kind) else 0)
					if int(b.get(String(k), 0)) != want:
						short.append("%s 种子 %d：%s → %s" % [kind, sd, str(a), str(b)])
						break
				plain.dispose()
				leaned.dispose()
		t.eq(short, [], "%s：每种挑了都多 %d 处、别的不动" % [ch_id, MaterialBias.EXTRA_NODES])
		var again := RunState.start(ch, 3, items, enemies)
		var first := RunState.start(ch, 3, items, enemies)
		t.eq(_kinds_of(again.map), _kinds_of(first.map), "%s：挑过以后章节资产没被改（不挑的图照旧）" % ch_id)
		again.dispose()
		first.dispose()
	t.eq(MaterialBias.normalize(&"magic"), &"runes", "老的晶石倾向 = 符文堆")
	t.eq(MaterialBias.normalize(&"nope"), MaterialBias.NONE, "不认识 = 无倾向")


static func run_run_save(t: TestCase) -> void:
	t.begin("作者 11-28 · 出征：倾向没开不给；开了每局按种子给三种（各不相同），挑哪种这一局就偏哪种，不在给的里面 = 无倾向；存档往返，v6 档迁上来 = 无倾向")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var ch := f.characters_for(c.chapter)
	t.check(f.bias_offers(c.chapter, 4).is_empty(), "倾向没开：不给")
	var s := f.begin(c.chapter, null, 3, [] as Array[int], ch[0] if not ch.is_empty() else null, [], null, &"", 0, -1, 0, 0, &"", null, &"", &"mine")
	t.check(s != null and s.material_bias == MaterialBias.NONE, "倾向没开：硬传也是无倾向")
	f.run = null
	f.meta.commissions.grants["bias"] = true
	var offers := f.bias_offers(c.chapter, 4)
	t.eq(offers.size(), mini(MaterialBias.OFFERS, f.bias_dirs(c.chapter).size()), "给三种（能选的够）")
	var uniq := {}
	for d in offers:
		uniq[d] = true
	t.eq(uniq.size(), offers.size(), "各不相同")
	t.check(offers.all(func(d) -> bool: return f.bias_dirs(c.chapter).has(d)), "只从这一章能选的方向里出")
	t.eq(f.bias_offers(c.chapter, 4), offers, "同一个种子给的一样")
	var differ := false
	for k in range(5, 30):
		differ = differ or f.bias_offers(c.chapter, k) != offers
	t.check(differ, "换种子会换")
	t.eq(MaterialBias.offers([&"mine"], 1), [&"mine"] as Array[StringName], "能选的不够三种：全给")
	var hg := ContentPaths.load_asset("chapters", "clockwork_hourglass") as ChapterDef
	if hg != null:
		var hk := f.material_kinds(hg)
		t.eq(hk.keys().map(func(k) -> String: return String(k)).filter(func(k: String) -> bool: return k == "grove"), [], "机关沙漏没有林地")
		var hd := f.bias_dirs(hg)
		t.check(not hd.has(&"grove"), "作者 12-05：只给这张图有的材料点种类（沙漏没有林地：%s）" % str(hd))
		t.check(hd.has(&"mine"), "有矿脉：矿脉照给")
	t.eq(f.bias_dirs(c.chapter).size(), 4, "自由模式四种材料点都有：四种都能给")
	var missing: StringName = &""
	for d in f.bias_dirs(c.chapter):
		if not offers.has(d):
			missing = d
	if missing != &"":
		s = f.begin(c.chapter, null, 4, [] as Array[int], ch[0] if not ch.is_empty() else null, [], null, &"", 0, -1, 0, 0, &"", null, &"", missing)
		t.check(s != null and s.material_bias == MaterialBias.NONE, "挑了没给的：无倾向")
		f.run = null
	s = f.begin(c.chapter, null, 4, [] as Array[int], ch[0] if not ch.is_empty() else null, [], null, &"", 0, -1, 0, 0, &"", null, &"", &"")
	t.check(s != null and s.material_bias == MaterialBias.NONE, "都不选：无倾向")
	f.run = null
	var want: StringName = offers[0] if not offers.is_empty() else &""
	s = f.begin(c.chapter, null, 4, [] as Array[int], ch[0] if not ch.is_empty() else null, [], null, &"", 0, -1, 0, 0, &"", null, &"", want)
	if s == null:
		t.check(false, "开得了局")
		Support.cleanup(PREFIX)
		return
	t.eq(s.material_bias, want, "挑了哪种就偏哪种")
	# 作者 12-05：出征时挑的那种，图上比同一种子不挑的多 EXTRA_NODES 处
	var plain := RunState.start(c.chapter, s.run_seed, c.items, c.enemies)
	if plain != null:
		t.eq(int(_kinds_of(s.map).get(String(want), 0)), int(_kinds_of(plain.map).get(String(want), 0)) + MaterialBias.EXTRA_NODES, "出征挑了%s：图上多 %d 处" % [want, MaterialBias.EXTRA_NODES])
		plain.dispose()
	t.eq(s.events.material_bias, s.material_bias, "交给了节点事件")
	if not s.map.entry_ids.is_empty() and s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
		t.eq(s.material_bias, want, "挑出生点不改倾向")
	var back := RunState.from_dict(s.to_dict(), c.chapter, c.items, c.enemies)
	t.check(back != null and back.material_bias == s.material_bias and back.events.material_bias == s.material_bias, "存档往返")
	t.check(not s.to_dict().has("spawn_bias"), "不再存出生点偏向")
	var old := s.to_dict()
	old["version"] = 6
	old.erase("material_bias")
	var up := RunMigrations.upgrade(old)
	t.eq([int(up["version"]), String(up["material_bias"])], [RunState.SAVE_VERSION, ""], "v6 → v7：无倾向")
	var legacy := s.to_dict()
	legacy["material_bias"] = "plant"
	var lb := RunState.from_dict(legacy, c.chapter, c.items, c.enemies)
	t.check(lb != null and lb.material_bias == &"grove" and lb.events.material_bias == &"grove", "12-05 前的局内存档：草木倾向读成林地")
	Support.cleanup(PREFIX)


static func run_vein_goal(t: TestCase) -> void:
	t.begin("342 B3 · 《核实矿脉》：只认矿点（到访目标的 search_kind）")
	ItemInstance.reset_uid_counter()
	var c := TestSupport.load_content("free_mode")
	var f := Support.flow(c, PREFIX)
	var book := f.meta.commissions
	book.arrived["cartographers"] = 1
	_done(book, [REDRAW])
	book.rep["cartographers"] = 10
	f.sync_commissions()
	var s := f.begin_direct(c.chapter, 21)
	var mod := CommissionModule.of(s)
	var mine: MapNode = null
	var plain: MapNode = null
	for nid in s.map.node_ids():
		var n := s.map.get_node(nid)
		if String(n.content.get("search_kind", "")) == "mine":
			mine = n
		elif n.type == &"search" and plain == null:
			plain = n
	t.check(mine != null and plain != null, "图上有矿点也有普通搜索点")
	if mine != null and plain != null:
		t.check(mod.on_visit(plain).filter(func(r: Dictionary) -> bool: return String(r["id"]) == "cartographers_verify_vein").is_empty(), "普通搜索点不算")
		t.check(not mod.on_visit(mine).filter(func(r: Dictionary) -> bool: return String(r["id"]) == "cartographers_verify_vein").is_empty(), "矿点算")
	Support.cleanup(PREFIX)


static func frame_prep_page(t: TestCase, root: Window) -> void:
	t.begin("作者 11-28 · 第三屏：倾向没开没有那一列；开了地图列表下面列「无倾向」+ 这一局给的三种，挑一种出征就偏它，默认都不选")
	Support.cleanup("char")
	var game = load(CS.GAME).instantiate()
	game.save_path = CS.SAVE
	game.meta_path = CS.META
	root.add_child(game)
	var flow: GameFlow = game.flow
	Support.pass_tutorials(flow)
	for gch in flow.chapters:
		if gch.grants_unlock != &"":
			flow.meta.grant_unlock(gch.grants_unlock)
	flow.new_run()
	var setup = game.base()
	t.eq(setup.last_page(), 2, "第三页就是最后一页")
	var at := -1
	for i in setup._chapters.size():
		if setup._chapters[i].id == &"free_mode":
			at = i
	t.check(at >= 0, "列着自由模式")
	if at < 0:
		game.queue_free()
		Support.cleanup("char")
		return
	setup.show_page(2)
	setup.choose_chapter(at)
	setup._sync_preview()
	var box: Control = setup.find_child("BiasPicker", true, false)
	t.check(box != null and not box.visible and setup.bias_offers().is_empty(), "倾向没开：那一列藏着、不给")
	t.check(setup.preview().biases.is_empty(), "出生点不再带偏向")
	flow.meta.commissions.grants["bias"] = true
	setup._preview_key = ""     # 同一张图重算（倾向刚开）
	setup._sync_preview()
	var offers: Array = setup.bias_offers()
	t.eq(offers, Array(flow.bias_offers(setup.chapter(), setup.run_seed)), "和开局算的一样（同一个种子）")
	t.eq(offers.size(), MaterialBias.OFFERS, "给三种")
	t.check(box != null and box.is_visible_in_tree(), "那一列露出来")
	t.eq(setup.bias_buttons().size(), offers.size() + 1, "「无倾向」+ 三种")
	t.eq(setup.chosen_bias(), MaterialBias.NONE, "默认都不选")
	t.check(setup.preview().biases.is_empty(), "出生点不带偏向")
	if offers.is_empty():
		game.queue_free()
		Support.cleanup("char")
		return
	var want: StringName = offers[-1]
	(setup.bias_buttons()[want] as Button).pressed.emit()
	t.eq(setup.chosen_bias(), want, "点键 = 挑它")
	t.check((setup.bias_buttons()[want] as Button).button_pressed and not (setup.bias_buttons()[MaterialBias.NONE] as Button).button_pressed, "按下态跟着")
	t.check(not setup.choose_bias(&"nope"), "没给的挑不了")
	# 作者 11-28 选 A：单独一块，标题 + 2×2 四张小签，停上去出悬浮窗
	t.check(setup.bias_buttons().values().all(func(b) -> bool: return b is BiasTag), "四张都是小签")
	var grid := (setup.bias_buttons()[want] as Control).get_parent() as GridContainer
	t.check(grid != null and grid.columns == 2, "2×2 排")
	t.eq((setup.bias_buttons()[MaterialBias.NONE] as Control).get_index(), 0, "无倾向在第一张")
	t.check(box.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == "材料倾向"), "标题「材料倾向」")
	(setup.bias_buttons()[want] as Button).mouse_entered.emit()
	t.eq(setup.bias_tip_text(), "这一局多出 %d 处%s，搜索也更容易出这一类材料" % [MaterialBias.EXTRA_NODES, UiText.t("bias.dir_" + String(want))], "停上去：出悬浮窗")
	var tag_r := (setup.bias_buttons()[want] as Control).get_global_rect()
	t.check(setup.bias_tip().get_global_rect().position.x >= tag_r.end.x, "悬浮窗在签右边")
	(setup.bias_buttons()[want] as Button).mouse_exited.emit()
	t.eq(setup.bias_tip_text(), "", "移开：收")
	(setup.bias_buttons()[MaterialBias.NONE] as Button).mouse_entered.emit()
	t.eq(setup.bias_tip_text(), "", "无倾向不出悬浮窗")
	var entries: Array = setup.preview().entry_ids()
	if not entries.is_empty():
		setup.pick_spawn(int(entries[0]))
	t.eq(setup.chosen_bias(), want, "挑出生点不改倾向")
	t.check(Support.depart(setup), "出发")
	t.eq(flow.run.material_bias if flow.run != null else &"?", want, "这一局就是这个方向")
	t.eq(flow.meta.flag(&"last_bias"), 0, "「上回的选择」不记材料倾向")
	game.queue_free()
	Support.cleanup("char")
