## GUILD-01 · 北境猎盟登场（docs/collaboration/推进/发布/2026-12-23-内容第十八批.md）：打赢雷鸣山径的首领才来，旧存档回营补一次；
## 五张剧情委托从接到交各走一遍，《留种的冬天》两条路都走；中途败退、撤离按现有规则留着；猎获证明要带回来；
## 追迹者没有目标说明原因、有目标真的在图上，头一回打赢能换一件兽材；没登场前告示和赠礼逐种子不变
extends RefCounted

const Support := preload("res://tests/run/flow_support.gd")
const MetaScreenScript := preload("res://ui/game/meta_screen.gd")
const PREFIX := "guild_01"
const HUNTERS := &"hunters"
const TOE := &"hunters_missing_toe"
const HIDE := &"hunters_old_hide"
const LEAD := &"hunters_first_lead"
const FIRE := &"hunters_upwind_fire"
const SEED := &"hunters_winter_seed"
const NAMED := &"hunters_named_elites"     # NOTE-04


static func _flow(c: TestSupport.Content, cleared: bool = true) -> GameFlow:
	ItemInstance.reset_uid_counter()
	var f := Support.flow(c, PREFIX)
	f.meta.runs = 5
	if cleared:
		f.meta.core_clears.append(&"thunder_ridge")
	f.sync_commissions()
	return f


static func _done(f: GameFlow, ids: Array, rep: int) -> void:
	for id: StringName in ids:
		f.meta.commissions.entries[String(id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}
	f.meta.commissions.rep[String(HUNTERS)] = rep
	f.sync_commissions()


static func _begin(f: GameFlow, c: TestSupport.Content, seed_: int) -> RunState:
	f.result = null
	f._settled = false
	var s := f.begin_direct(c.chapter, seed_)
	if s != null and s.phase == RunState.Phase.PICK_SPAWN:
		f.pick_spawn(s.map.entry_ids[0])
	return s


## 站到一个点上（只走委托那几个钩子：到达、事件、走完），不跑别的内容
static func _enter(s: RunState, id: int) -> void:
	s.travel.current_id = id
	var i := MoveIntent.new()
	i.to_id = id
	s.travel.entering.emit(i, true, true)


static func _kinds(s: RunState, kind: StringName) -> Array:
	return CommissionModule.of(s).tracks.marks.filter(func(m: Dictionary) -> bool: return m["kind"] == String(kind))


## 真的打赢一场：这个点放上 [param enemy]，体力和火力给足
static func _win(s: RunState, enemy: StringName, node: MapNode = null) -> GridInventory:
	var n := node if node != null else s.current_node()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	if node == null:
		n.content.merge(EnemyPlacer.build_for(s.enemies.enemy(enemy), &"battle", s.pool, s.items, 1, rng, s.carry_rule, s.bag_pool)["content"], true)
	s.board.requires_bag = false     # 没带包：直接摆在棋盘上
	s.pending_loot = null     # 上一场没捡的先扔了，不然两份并成一份
	var got: Array[GridInventory] = []
	var take := func(_n: MapNode, corpse: GridInventory) -> void: got.append(corpse)
	s.events.loot_ready.connect(take)
	s.events.last_battle = {"content": n.content, "enemy": null, "type": "battle", "node": n.id}
	s.events.battle_finished.emit(n, null, true)
	s.events._settle_won(n, &"battle", n.content)
	s.events.loot_ready.disconnect(take)
	return got[0] if not got.is_empty() else null


static func _find(box: GridInventory, id: StringName) -> ItemInstance:
	for i: ItemInstance in (box.items() if box != null else []):
		if i.def.id == id:
			return i
	return null


static func run_content(t: TestCase) -> void:
	t.begin("GUILD-01 · 五张委托、三种纸条、节点；内容自洽")
	var fac := Commissions.faction(HUNTERS)
	t.eq([fac.listed, fac.arrives, fac.arrive_chapter, fac.permit], [true, Commissions.ARRIVES_CORE, &"thunder_ridge", LEAD], "登场条件、许可单")
	var all := Commissions.of_faction(HUNTERS)
	t.eq(all.map(func(d: CommissionDef) -> StringName: return d.id), [TOE, HIDE, LEAD, FIRE, SEED, NAMED], "先后（最后一张是 NOTE-04 的）")
	t.eq(all.map(func(d: CommissionDef) -> int: return Commissions.reputation_of(d)), [10, 5, 5, 5, 5, 5], "声望照地图协会")
	t.eq(all.map(func(d: CommissionDef) -> int: return Commissions.required_rep(d)), [0, 0, 10, 10, 25, 10], "要多少声望")
	t.eq(fac.regular.map(func(r: Dictionary) -> String: return String(r["goal"])), ["defeat_enemies", "hand_in", "visit_tracks", "near_beast", "watch_beast"], "五种纸条（后两种是 GUILD-02）")
	t.eq(preload("res://ui/game/commission_panel.gd").where_text(all[0]), UiText.t("commission.where_report"), "回营还要答一句的，卡上不说「不用回营」")
	t.eq(Commissions.validate_all(Commissions.defs(), Commissions.factions()), [] as Array[String], "前置都对得上")
	for d in all:
		for st in d.stages:
			for o: Dictionary in d.report.get("options", []) + st.params.get("options", []) + st.params.get("spots", []) + st.params.get("found", []):
				for key: String in ["text", "say"]:
					t.check(String(o.get(key, "")).length() <= 40, "%s：一条不超过 40 字" % d.id)
					t.check(not o.has(key) or String((o.get(key + "s", {}) as Dictionary).get("en", "")) != "", "%s：有英文" % d.id)
	t.eq(TestSupport.load_content().items.get_def(&"hunter_proof").description, "", "说明留空")


static func run_arrival(t: TestCase) -> void:
	t.begin("GUILD-01 · 登场：没打赢山径不来；打赢后结算时来；旧存档回营补一次、只通知一次")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c, false)
	var book := f.meta.commissions
	t.check(not book.arrived.has("hunters") and book.state_of(TOE) == "", "没打赢：没来，首单没有")
	t.eq(Commissions.arrive(book, 6, [&"sunken_mine"]).has(HUNTERS), false, "打赢别的图不算")
	t.check(Commissions.arrive(book, 6, [&"thunder_ridge"]).has(HUNTERS), "打赢山径：结算时来")
	t.eq(int(book.arrived["hunters"]), 6, "记第几局")
	f = _flow(c, true)
	book = f.meta.commissions
	t.check(book.arrived.has("hunters") and book.state_of(TOE) == CommissionBook.TAKEN, "旧存档：回营就来，首单自动接上")
	t.eq(Commissions.arrive_late(book, 9, f.meta.core_clears), [] as Array[StringName], "只补一次")
	var back := MetaState.from_dict(f.meta.to_dict(), c.items, f.meta_rules)
	t.eq(back.commissions.arrived, book.arrived, "存读后还在")
	Support.cleanup(PREFIX)


static func run_missing_toe(t: TestCase) -> void:
	t.begin("GUILD-01 · 《缺了一趾的印》：两处足迹走到就算、败退也算；营地比对选错能重来，选对结案 +10；《旧皮新伤》接着来")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var book := f.meta.commissions
	var s := _begin(f, c, 11)
	var mod := CommissionModule.of(s)
	var marks := _kinds(s, CommissionTracks.TRACK)
	t.eq(marks.size(), 3, "要两处，标三处")
	t.check(marks.all(func(m: Dictionary) -> bool: return CommissionTracks.QUIET.has(s.map.get_node(int(m["node"])).type)), "都是普通点")
	t.eq(mod.marks().size(), 3, "地图上写得出来")
	var heard: Array = []
	mod.said.connect(func(x: String) -> void: heard.append(x))
	_enter(s, int(marks[0]["node"]))
	t.eq(mod.progress(TOE, 0), 1, "一处")
	_enter(s, int(marks[0]["node"]))
	t.eq(mod.progress(TOE, 0), 1, "同一处不再记")
	# 读档：标的点、进度都在
	var back := CommissionModule.new()
	back.restore(JSON.parse_string(JSON.stringify(mod.to_dict())))
	t.eq([back.tracks.marks, back.rows], [mod.tracks.marks, mod.rows], "存读后一样")
	s.fail(&"time_out")
	f._settle_run()
	t.eq(int(book.entry(TOE)["progress"]), 1, "败退：走过的那处留着")
	s = _begin(f, c, 12)
	mod = CommissionModule.of(s)
	mod.said.connect(func(x: String) -> void: heard.append(x))
	_enter(s, int(_kinds(s, CommissionTracks.TRACK)[0]["node"]))
	t.eq(heard, ["三只爪印都很深，唯独右后爪浅了一半。", "右后爪的印里少一趾，伤口早就长好了。"], "每处看见了什么")
	s.travel.moved.emit(MoveIntent.new(), false)
	t.eq(mod.marks(), {}, "够了就不再标")
	s.fail(&"time_out")
	f._settle_run()
	t.check(Commissions.is_ready(book, TOE), "足迹看够了，等回营报告")
	t.check(not bool(f.claim_commission(TOE)["ok"]), "没认出来领不到酬")
	var wrong := f.choose_commission(TOE, "boar")
	t.eq([wrong["ok"], wrong["wrong"], book.state_of(TOE)], [false, true, CommissionBook.READY], "选错：没记，还能选")
	t.eq(bool(f.choose_commission(TOE, "nothing")["ok"]), false, "没有的选项不认")
	var got := f.choose_commission(TOE, "wolf")
	t.eq([got["ok"], got["done"], book.is_done(TOE), book.rep_of(HUNTERS)], [true, true, true, 10], "选对：当场结案 +10")
	t.eq(bool(f.choose_commission(TOE, "wolf")["ok"]), false, "办完了不能再办")
	t.check(book.state_of(HIDE) == CommissionBook.TAKEN and book.state_of(LEAD) == CommissionBook.TAKEN, "后两张接上")
	f.choose_commission(HIDE, "bear")
	t.check(not book.is_done(HIDE), "熊爪不对")
	f.choose_commission(HIDE, "lynx")
	t.eq([book.is_done(HIDE), book.rep_of(HUNTERS)], [true, 15], "猞猁爪：办成 +5")
	t.eq(book.state_of(FIRE), CommissionBook.TAKEN, "《逆风的营火》接上")
	Support.cleanup(PREFIX)


static func run_first_lead(t: TestCase) -> void:
	t.begin("GUILD-01 · 《头一次带队》：营地选猎物；别的敌人不给证明，打赢它给一份；没带出来重做，带出来才算")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var book := f.meta.commissions
	_done(f, [TOE, HIDE], 15)
	t.eq(book.state_of(LEAD), CommissionBook.TAKEN, "接上")
	t.check(bool(f.choose_commission(LEAD, "tusk_boar")["ok"]), "选獠牙野猪")
	var d := Commissions.def(LEAD)
	t.eq(Commissions.stage_text(d, 0, "tusk_boar"), "击败獠牙野猪，带回猎获证明", "任务写明是哪头")
	t.eq(Commissions.stage_text(d, 0), "击败选定的猎物，带回猎获证明", "没选时的写法")
	var s := _begin(f, c, 21)
	t.check(_find(_win(s, &"flame_wolf"), &"hunter_proof") == null, "打赢焰狼：没有证明")
	var box := _win(s, &"tusk_boar")
	var proof := _find(box, &"hunter_proof")
	t.not_null(proof, "打赢獠牙野猪：尸体里有证明")
	if proof == null:
		return
	box.remove(proof.uid)
	t.check(s.board.try_add(proof, true), "装进背包")
	t.check(_find(_win(s, &"tusk_boar"), &"hunter_proof") == null, "身上有了就不再给第二份")
	s.fail(&"time_out")
	f._settle_run()
	t.check(book.state_of(LEAD) == CommissionBook.TAKEN and String(book.entry(LEAD)["pick"]) == "tusk_boar", "败退：证明丢了，要重做，选过的留着")
	s = _begin(f, c, 22)
	t.eq(CommissionModule.of(s).pick_of(LEAD), "tusk_boar", "下一局还是它")
	proof = _find(_win(s, &"tusk_boar"), &"hunter_proof")
	s.board.try_add(proof, true)
	s.force_extract()
	f._settle_run()
	t.check(Commissions.is_ready(book, LEAD), "带出来：办成")
	t.check(not f.meta.warehouse.items().any(func(i: ItemInstance) -> bool: return i.def.id == &"hunter_proof"), "证明不进仓库")
	t.check(bool(f.claim_commission(LEAD)["done"]), "点【完成】")
	t.eq(book.rep_of(HUNTERS), 20, "+5")
	Support.cleanup(PREFIX)


static func run_upwind_fire(t: TestCase) -> void:
	t.begin("GUILD-01 · 《逆风的营火》：两处痕迹和三处歇脚处一起标，走错说一句、划掉，再去对的那处")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	_done(f, [TOE, HIDE], 15)
	var s := _begin(f, c, 31)
	var mod := CommissionModule.of(s)
	var heard: Array = []
	mod.said.connect(func(x: String) -> void: heard.append(x))
	t.eq(_kinds(s, CommissionTracks.CLUE).size(), 2, "一起标出两处痕迹")
	for i in 2:
		_enter(s, int(_kinds(s, CommissionTracks.CLUE)[0]["node"]))
	t.eq(heard, ["草全朝南倒，风是从北面来的。", "一堆冷灰，柴是湿的，火根本没烧透。"], "痕迹说明风向和潮气")
	s.travel.moved.emit(MoveIntent.new(), false)
	t.eq(_kinds(s, CommissionTracks.CLUE).size(), 0, "看过的不再标")
	var camps := _kinds(s, CommissionTracks.CAMP)
	t.eq(camps.map(func(m: Dictionary) -> int: return int(m["i"])), [0, 1, 2], "标出三处")
	var texts := mod.marks().values()
	texts.sort()
	t.eq(texts, ["北面空地", "南面石壁", "水边低地"], "写着是哪儿")
	_enter(s, int(camps[0]["node"]))
	t.check(mod.waiting(&"pick_camp").size() == 1 and String(heard[-1]).ends_with("换一处。"), "北面空地：不对，还能再挑")
	t.eq(mod.marks().size(), 2, "划掉了")
	_enter(s, int(camps[2]["node"]))
	t.eq(mod.waiting(&"pick_camp").size(), 0, "南面石壁：对")
	s.fail(&"time_out")
	f._settle_run()
	t.check(Commissions.is_ready(f.meta.commissions, FIRE), "现场报告：败退也算")
	f.claim_commission(FIRE)
	t.eq(f.meta.commissions.rep_of(HUNTERS), 20, "+5")
	Support.cleanup(PREFIX)


static func run_winter_seed(t: TestCase) -> void:
	t.begin("GUILD-01 · 《留种的冬天》：放走当场办成；打猎要打赢那头；声望一样，回信不同")
	var c := TestSupport.load_content("free_mode", ["events"])
	var reps := {}
	for path: StringName in [CommissionModule.SPARE, CommissionModule.HUNT]:
		var f := _flow(c)
		var book := f.meta.commissions
		_done(f, [TOE, HIDE, LEAD, FIRE], 25)
		t.eq(book.state_of(SEED), CommissionBook.TAKEN, "25 声望、前两份办完：接上")
		var s := _begin(f, c, 41)
		var dens := _kinds(s, CommissionTracks.DEN)
		t.eq(dens.size(), 1, "标出母兽")
		var node := s.map.get_node(int(dens[0]["node"]))
		t.check(Support.walk_to(f, node.id, GameFlow.Screen.EVENT), "走过去")
		t.eq(f.screen, GameFlow.Screen.EVENT, "弹出事件")
		var ev := s.events.pending_event()
		t.eq(String(ev.id) if ev != null else "", "hunters_den", "是带崽的母兽")
		var beast := CommissionTracks.prey(s)
		if path == CommissionModule.SPARE:
			f.choose_event(0)
		else:
			f.choose_event(1)
			t.eq(f.screen, GameFlow.Screen.PREBATTLE, "进战前")
			t.eq(String(node.content.get("enemy", "")), String(beast.id), "打的就是它")
			t.eq(CommissionModule.of(s).waiting(&"wild_family").size(), 1, "还没打赢：没记")
			_win(s, beast.id, node)
		t.eq(CommissionModule.of(s).waiting(&"wild_family").size(), 0, "了结了")
		s.fail(&"time_out")
		f._settle_run()
		t.eq([Commissions.is_ready(book, SEED), String(book.entry(SEED)["pick"])], [true, String(path)], "记着选了哪条路")
		var said := Commissions.def(SEED).reply(String(path))
		var got := f.claim_commission(SEED)
		reps[path] = [bool(got["done"]), book.rep_of(HUNTERS), said]
		t.eq(String(book.receipts[0].get("pick", "")), String(path), "回执里也记着")
	t.eq(reps[&"spare"].slice(0, 2), reps[&"hunt"].slice(0, 2), "声望一样")
	t.check(reps[&"spare"][2] != "" and reps[&"hunt"][2] != "" and reps[&"spare"][2] != reps[&"hunt"][2], "回信不同")
	Support.cleanup(PREFIX)


static func run_notes(t: TestCase) -> void:
	t.begin("GUILD-01 · 三种纸条：打赢野兽、交兽材、足迹；没登场前告示和赠礼逐种子不变")
	var c := TestSupport.load_content("free_mode")
	var f := _flow(c)
	var book := f.meta.commissions
	_done(f, [TOE, HIDE, LEAD, FIRE, SEED, NAMED], 30)
	t.check(Commissions.regular_open(book, Commissions.faction(HUNTERS)), "常规开了")
	book.notes = {}
	var id := 0
	for r in Commissions.faction(HUNTERS).regular:
		id += 1
		book.notes["note_%d" % id] = {"faction": "hunters", "goal": r["goal"], "params": (r.get("params", {}) as Dictionary).duplicate(), "count": 1, "band": 0, "left": 3,
			"name": r["name"], "text": r["text"], "names": r["names"], "texts": r["texts"], "funds": 10}
	var parts: Array = c.items.ids().filter(func(x: StringName) -> bool: return Commissions.hand_in_fits(NoticeBoard.def_of("note_2", book.notes["note_2"]).stages[0], c.items.get_def(x)))
	t.check(parts.has(&"beast_hide") and not parts.has(&"iron_ingot") and not parts.has(&"hunting_bag"), "收兽材：兽皮收，铁锭、猎袋不收")
	for i in [1, 3]:
		book.entries["note_%d" % i] = {"state": CommissionBook.TAKEN, "stage": 0, "progress": 0, "keys": [], "times": 0, "pick": "", "seq": i}
	var s := _begin(f, c, 51)
	var mod := CommissionModule.of(s)
	var raider: StringName = &"raider"
	_win(s, raider)
	t.eq(mod.waiting(&"defeat_enemies").size(), 1, "打赢人：不算")
	_win(s, &"flame_wolf")
	t.eq(mod.waiting(&"defeat_enemies").size(), 0, "打赢野兽：算")
	_enter(s, int(_kinds(s, CommissionTracks.TRACK)[0]["node"]))
	t.eq(mod.waiting(&"visit_tracks").size(), 0, "一处足迹")
	Support.cleanup(PREFIX)
	# 没登场：告示栏、赠礼不出它的
	for seed_ in 6:
		var g := _flow(c, false)
		for fid in ["legion", "society", "greylamp"]:
			g.meta.commissions.rep[fid] = 25
		g.meta.runs = seed_
		_done_all(g)
		g.sync_commissions()
		NoticeBoard.first_fill(g.meta)
		t.check(g.meta.commissions.notes.values().all(func(n: Dictionary) -> bool: return String(n["faction"]) != "hunters"), "没登场：没有它的纸条")
	t.check(not Commissions.listed_factions().any(func(x: FactionDef) -> bool: return x.id == HUNTERS), "没登场：阵营页不列")
	Support.cleanup(PREFIX)


static func _done_all(f: GameFlow) -> void:
	for d in Commissions.defs():
		if d.faction != HUNTERS:
			f.meta.commissions.entries[String(d.id)] = {"state": CommissionBook.DONE, "stage": 0, "progress": 0, "keys": [], "times": 1, "pick": "", "seq": 0}


static func run_tracker(t: TestCase) -> void:
	t.begin("GUILD-01 · 追迹者：预览列的就是开局图上有的；没有野兽的图写原因；每次打赢的兽材都能换同稀有度的；辨迹多一行")
	var eff := Specialties.effect_of(HUNTERS)
	var f_def := Commissions.faction(HUNTERS)
	t.eq([Specialties.rep(f_def), Specialties.trial_rep(f_def), Specialties.name_of(f_def)], [25, 10, "追迹者"], "25 开放，10 试用")
	for ch: String in ["thunder_ridge", "sunken_mine", "frozen_ford", "free_mode"]:
		var c := TestSupport.load_content(ch)
		var rules: NodeRules = ContentPaths.load_asset("node_rules", String(c.chapter.node_rules))
		var seen := {}
		for seed_ in 4:
			var scale := StringName(c.chapter.default_scale()) if c.chapter.has_method(&"default_scale") else &""
			var ctx := {"graph": c.chapter.map_source.resolve(seed_ + 1, scale), "rules": rules, "chapter": c.chapter, "enemies": c.enemies, "scale": scale}
			var s := RunState.start(c.chapter, seed_ + 1, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [], null, [], null, {}, scale)
			var real := {}
			for id in s.map.node_ids():
				var n := s.map.get_node(id)
				var e := c.enemies.enemy(StringName(String(n.content.get("enemy", "")))) if n.type == &"battle" else null
				if e != null and e.species == &"beast":
					real[e.id] = true
			var want: Array = real.keys()
			Ids.sort(want)
			var shown: Array = eff.picks_in(ctx)
			t.eq(shown, want, "%s 种子 %d：预览 = 真图" % [ch, seed_ + 1])
			for p in shown:
				seen[p] = true
			t.check(eff.why(ctx, &"storm_matriarch") != "", "不在图上的不能选")
			t.eq(eff.why(ctx, &"") != "", shown.is_empty(), "挑不出来时有原因")
		t.check(not seen.is_empty(), "%s：有得追" % ch)
	var clock := TestSupport.load_content("clockwork_hourglass")
	t.eq(eff.why({"graph": null, "rules": null, "chapter": clock.chapter, "enemies": clock.enemies, "scale": &""}, &""), UiText.t("spec.no_beast"), "钟楼没有野兽：写原因")


static func run_tracker_swap(t: TestCase) -> void:
	t.begin("GUILD-01 · 追迹者一局：指最近的踪迹、标在图上；打赢它的每件兽材都备好两样，一件换一次，回回都有；存读后还在；辨迹")
	var c := TestSupport.load_content("thunder_ridge")
	var f := _flow(c)
	f.meta.commissions.rep["hunters"] = 50
	var probe := RunState.start(c.chapter, 3, c.items, c.enemies, c.sets)
	var beast := &""
	for id in probe.map.node_ids():
		var n := probe.map.get_node(id)
		if n.type == &"battle" and beast == &"" and c.enemies.enemy(StringName(String(n.content.get("enemy", "")))) != null and c.enemies.enemy(StringName(String(n.content.get("enemy", "")))).species == &"beast":
			beast = StringName(String(n.content["enemy"]))
	f.meta.grant_unlock(&"main:thunder_ridge")
	for ch in f.chapters:
		if ch.requires_unlock != &"":
			f.meta.grant_unlock(ch.requires_unlock)
	f.meta.funds = 15     # FACTION-HIRE：雇一项的钱
	f.hires = [{"faction": "hunters", "pick": String(beast)}]
	f.result = null
	var s := f.begin(c.chapter, null, 3, [] as Array[int], null, [], null, &"", 0, probe.map.entry_ids[0])
	t.check(s != null, "出发：%s" % f.specialty_why)
	if s == null:
		return
	var m := SpecialtyModule.of(s)
	t.check(m.hints.size() >= 1 and String(m.hints[0]["enemy"]) == String(beast), "指了路")
	t.eq(String(s.map.get_node(int(m.hints[0]["to"])).content.get("enemy", "")), String(beast), "那个点真有它")
	t.check(SpecialtyRoute.marks(m).has(int(m.hints[0]["to"])), "标在图上")
	t.eq(m.rows().size(), 1, "辨迹：状态多一行 %s" % str(m.rows()))
	t.check(_win(s, &"raider") != null and not m.slots[0].data.has("swap"), "打赢别的不算")
	var box := _win(s, beast)
	var ready: Array = (m.slots[0].data["swap"] as Dictionary).keys()
	t.check(not ready.is_empty(), "兽材备好了两样")
	if ready.is_empty():
		return
	var part := box.get_item(int(ready[0]))
	box.remove(part.uid)
	t.check(s.board.try_add(part, true), "拿进背包")
	var back := SpecialtyModule.new()
	back.restore(JSON.parse_string(JSON.stringify(m.to_dict())))
	t.eq(back.slots[0].data, m.slots[0].data, "存读后一样")
	var acts := m.actions(part)
	t.eq(acts.size(), 2, "两样可换")
	t.check(acts.all(func(a: Dictionary) -> bool: return s.items.get_def(StringName(String(a["id"]).trim_prefix("trail_"))).rarity == part.def.rarity), "同稀有度")
	var want := StringName(String(acts[0]["id"]).trim_prefix("trail_"))
	t.check(String((acts[0]["run"] as Callable).call()) != "", "换")
	t.check(not s.board.has_item(part.uid) and _find(s.board, want) != null, "原来那件没了，换来的在包里")
	t.check((acts[1]["run"] as Callable).call() == "" and m.actions(_find(s.board, want)).is_empty(), "换来的不再换")
	var left := (m.slots[0].data["swap"] as Dictionary).size()
	_win(s, beast)
	t.check((m.slots[0].data["swap"] as Dictionary).size() > left, "第二回打赢照样备")
	Support.cleanup(PREFIX)


static func frame_camp(t: TestCase, root: Window) -> void:
	t.begin("GUILD-01 · 营地：来了只通知一次；【比对】弹三样，选错板上写原因，选对结案；没有野兽可追时卡上写原因")
	var spec := load("res://tests/ui/test_faction_specialty.gd")
	var game = spec._game(root, {"hunters": 5})
	var f: GameFlow = game.flow
	f.meta.runs = 5
	f.meta.core_clears.append(&"thunder_ridge")
	f._go(GameFlow.Screen.META)
	var base = game.base()
	t.eq(base.arrival_due(), HUNTERS, "该通知了")
	base.close_arrival(HUNTERS)
	t.eq(base.arrival_due(), &"", "看过就不再通知")
	base.show_tab("commissions")
	var card: Node = base._commissions.find_child("Card_hunters_missing_toe", true, false)
	t.not_null(card, "首单钉在板上")
	t.check(card != null and card.find_child("Choose_*", true, false) == null, "足迹没看够：没有【比对】")
	(f.meta.commissions.entries[String(TOE)] as Dictionary)["state"] = CommissionBook.READY
	f.meta.changed.emit()
	t.not_null(base._commissions.find_child("Choose_hunters_missing_toe", true, false), "看够了：【比对】")
	t.check(base._commissions.find_child("Finish_hunters_missing_toe", true, false) == null, "没有直接的【完成】")
	var win: Control = base.show_choice(TOE)
	t.eq(win.find_children("Choice_*", "Button", true, false).size(), 3, "三样")
	base.pick_choice(TOE, "boar")
	t.check(not f.meta.commissions.is_done(TOE) and base.arrival() != null and base.arrival().find_children("Choice_*", "Button", true, false).size() == 3, "选错：还能选")
	base.pick_choice(TOE, "wolf")
	t.check(f.meta.commissions.is_done(TOE), "选对：结案")
	var picker := SpecialtyPicker.new()
	root.add_child(picker)
	f.meta.commissions.rep["hunters"] = 25
	picker.show_choice(f.meta.commissions, [] as Array[Dictionary], func(_f: StringName, _p: StringName) -> String: return UiText.t("spec.no_beast"), func(_f: StringName) -> bool: return false, func(_f: StringName) -> Array[StringName]: return [])
	var key := picker.find_child("Spec_hunters", true, false).find_child("Key", true, false) as Button
	t.check(key != null and key.disabled, "没有野兽：不能选")
	t.check(picker.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return l.text == UiText.t("spec.no_beast")), "卡上写着原因")
	picker.queue_free()
	spec._close(game)
