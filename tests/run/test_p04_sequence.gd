## P04-5 返修（Codex c3d54b121 第 2 条）· A3 确定性：同一个搜索点、同一串操作跑两遍，第二遍在中间插入悬停（悬浮窗和构筑提示）、
## 取消（开试摆挪了又撤销、不确认）、重载（存档退出、换一个游戏场景读回再进这个点）和遭遇，对照之后的随机结果：
## 每次搜到的定义、词条、遭遇与否，以及之后那一场战斗和战利品。走真游戏场景和出发页（[code]p04_formal.gd[/code]）
extends RefCounted

const Formal := preload("res://tests/run/p04_formal.gd")
const Support := preload("res://tests/run/flow_support.gd")
const Loop := preload("res://tests/run/test_p04_loop.gd")
const Trial := preload("res://core/run/layout_trial.gd")
const PREFIX := "p04seq"


static func _line(inst: ItemInstance) -> String:
	return "%s%s" % [inst.def.id, JSON.stringify(ItemAffixes.of(inst).get("rolls", []))]


## 一次搜索的记录：第几次、搜到的（定义 + 词条，按定义排序，不含编号）、遭遇了谁
static func _record(session: SearchSession, res: Dictionary) -> String:
	var got: Array = session.last_new.map(func(i: ItemInstance) -> String: return _line(i))
	got.sort()
	var enc: Dictionary = res.get("encounter", {})
	return "第%d搜:%s%s" % [session.searches_done, ",".join(got), (" 遭遇 " + String(enc.get("enemy", "?"))) if not enc.is_empty() else ""]


## 悬停：对搜到的每一件和背包里的每一件生成悬浮窗正文与构筑提示（玩家把鼠标放上去时界面调的就是这两个）
static func _hover(run: RunState, list: Array) -> int:
	var n := 0
	for raw in list + run.board.items():
		var inst := raw as ItemInstance
		ItemTooltip.describe_full(inst, run.board)
		BuildTip.rows(inst, run.board, [] as Array[int], run.active_faith_id())
		n += 1
	return n


## 取消：开试摆、把背包里第一件非包的东西挪到地上，再撤销；不确认就关掉
static func _cancel(t: TestCase, run: RunState) -> void:
	var trial := Trial.new(run)
	var before := run.board.to_dict()
	for raw in run.board.items():
		var inst := raw as ItemInstance
		if not run.board.acts_as_bag(inst.def):
			t.check(trial.move(inst.uid, inst.origin, inst.rotation, [] as Array[int], true), "试摆里挪了 %s" % inst.def.id)
			t.check(trial.undo(), "撤销")
			break
	t.eq(run.board.to_dict(), before, "没确认：背包原样")


## 每打完一场记一行（搜索遭遇的那一场也记）
static func _watch(run: RunState, out: Array[String]) -> void:
	run.events.battle_finished.connect(func(n: MapNode, res: BattleResult, won: bool):
		out.append("战斗 %d:%s %.1f 秒" % [n.id, "胜" if won else "负", res.duration_sec()]))


## 跑一遍：出发 → 出生点 → 搜索点，连搜 [param times] 次；[param noisy] 时第一次搜完插入悬停、取消、重载，
## 重载后从事件屏再进这个点接着搜。之后走最近的战斗点，记战斗和战利品。返回记录
static func play(t: TestCase, root: Window, route: Dictionary, times: int, noisy: bool) -> Array[String]:
	var out: Array[String] = []
	var g := Formal.game(root, PREFIX)
	var flow: GameFlow = g.flow
	var run := Formal.depart(g, int(route["seed"]))
	if run == null:
		g.free()
		return out
	flow.pick_spawn(int(route["entry"]))
	flow.step_to(int(route["node"]))
	var node_id := int(route["node"])
	_watch(run, out)
	flow.choose_event(0)     # 事件屏「搜索」= 开会话并搜第一次
	var session := run.events.current_search
	if session == null:
		g.free()
		return out
	out.append(_record(session, {"encounter": session.encounter}))
	for raw in session.last_new:
		flow.seen_loot[(raw as ItemInstance).uid] = true
	if noisy:
		t.check(_hover(run, session.last_new) > 0, "悬停：搜到的和背包里的都看过")
		_cancel(t, run)
		t.check(flow.close_search(), "关掉搜索屏（亮过的落到地上）→ 事件屏「再搜 / 走」")
		t.eq(flow.screen, GameFlow.Screen.EVENT, "停在「再搜 / 走」")
		t.check(flow.save_and_quit(), "就在这一屏存档退出")
		g.free()
		g = Formal.game(root, PREFIX, true)
		flow = g.flow
		t.check(flow.continue_run(), "换场景读回")
		run = flow.run
		run.chapter = Formal.chapter_of(flow, run.chapter.id)     # 读档从盘上重新取章节：换回这条固定路线用的那份（CHARM-ID-01）
		_watch(run, out)
		t.eq(run.travel.current_id, node_id, "还站在这个搜索点")
		t.eq(flow.screen, GameFlow.Screen.EVENT, "读回来还是「再搜 / 走」")
		t.check(flow.choose_event(0), "选「再搜」")
		session = run.events.current_search
		t.not_null(session, "重载后接着搜同一个点")
		if session == null:
			g.free()
			return out
		out.append(_record(session, {"encounter": session.encounter}))     # 「再搜」那一下已经搜了第二次
		for raw in session.last_new:
			flow.seen_loot[(raw as ItemInstance).uid] = true
	while session != null and session.active and session.searches_done < times and session.can_search():
		var res := session.search()
		out.append(_record(session, res))
		for raw in session.last_new:
			flow.seen_loot[(raw as ItemInstance).uid] = true
		if noisy:
			_hover(run, session.last_new)
	if session != null and not session.encounter.is_empty():
		t.eq(session.last_new.size(), 0, "遭遇的那一次没有东西")
	if noisy and flow.screen == GameFlow.Screen.PREBATTLE:
		# 遭遇：战前准备屏上再悬停、存档退出、换场景读回，再开打
		_hover(run, [])
		t.check(flow.save_and_quit(), "遭遇的战前准备屏上存档退出")
		g.free()
		g = Formal.game(root, PREFIX, true)
		flow = g.flow
		t.check(flow.continue_run(), "读回")
		run = flow.run
		run.chapter = Formal.chapter_of(flow, run.chapter.id)     # 读档从盘上重新取章节：换回这条固定路线用的那份（CHARM-ID-01）
		_watch(run, out)
		t.eq(flow.screen, GameFlow.Screen.PREBATTLE, "读回来还是这场遭遇的战前准备")
		session = run.events.current_search
	if session != null and session.active:
		session.leave()
	Support.settle(flow)
	var battle := Loop._nearest(run, &"battle")
	if battle >= 0:
		Support.walk_to(flow, battle, GameFlow.Screen.LOOT)
		if run.pending_loot != null:
			var loot: Array = run.pending_loot.items().map(func(i: ItemInstance) -> String: return _line(i))
			loot.sort()
			out.append("战利品:" + ",".join(loot))
	g.free()
	Support.cleanup(PREFIX)
	return out


const ROUTES := [{"seed": 16, "entry": 7, "node": 16}, {"seed": 10, "entry": 6, "node": 5}, {"seed": 38, "entry": 4, "node": 13}]


static func frame_same_node_interleaved(t: TestCase, root: Window) -> void:
	t.begin("P04-5 返修 · A3 同一个搜索点：第一次搜完插入悬停、取消、关屏、在「再搜 / 走」上存档读档，遭遇时在战前准备屏再存档读档；之后每次搜到的定义、词条、遭遇，下一场战斗和战利品，都和连着搜的那一遍一样。换三个种子")
	for route in ROUTES:
		var plain := play(t, root, route, 3, false)
		var noisy := play(t, root, route, 3, true)
		print("[p04-seq] 种子 %d 点 %d 连着搜：%s" % [int(route["seed"]), int(route["node"]), plain])
		print("[p04-seq] 种子 %d 点 %d 插入后：%s" % [int(route["seed"]), int(route["node"]), noisy])
		t.check(plain.size() >= 3, "种子 %d：有记录（%d 条）" % [int(route["seed"]), plain.size()])
		t.eq(noisy, plain, "种子 %d：插入悬停、取消、重载、遭遇后逐条一样" % int(route["seed"]))


## ---- Codex 196e8d143 第 1 条：随机状态只在开了入口的新局里记 ----
## 下面在局状态层（不开场景）跑：第一个普通搜索点，三种走法对照
## 连搜：开会话连搜三次；存读：搜一次 → 存档文本读回 → 再开这个点接着搜；丢会话：搜一次 → 内存里丢掉会话（[code]current_search = null[/code]）→ 再开。
## 丢会话等于改动前读档的效果：新会话从这个点的种子从头抽（[method NodeEvents._rng_for]）
const RNG_KEYS := [SearchSession.RNG_KEY, NodeEvents.BLESS_RNG_KEY]


static func _content(id: String) -> TestSupport.Content:
	return TestSupport.load_content(id, ["faiths"])


static func _begin(c: TestSupport.Content, run_seed: int, on: Variant, faith: StringName) -> RunState:
	var ch := c.chapter
	if on != null:
		ch = c.chapter.duplicate() as ChapterDef
		ch.build_sample = bool(on)
	var s := RunState.start(ch, run_seed, c.items, c.enemies, c.sets)
	if s != null and s.phase == RunState.Phase.PICK_SPAWN:
		s.pick_spawn(s.map.entry_ids[0])
	if s != null and faith != &"":
		s.choose_starting_faith(faith)     # 激活了信仰，搜索神赐走 chance_active 那条（真的消耗神赐随机数）
	return s


## 全图节点内容里新键的快照：「节点编号:键」排序
static func _keys(s: RunState) -> Array[String]:
	var out: Array[String] = []
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		for k in RNG_KEYS:
			if n.content.has(k):
				out.append("%d:%s" % [id, k])
	out.sort()
	return out


static func _first_search(s: RunState) -> MapNode:
	for id in s.map.node_ids():
		var n := s.map.get_node(id)
		if n.type == &"search" and not n.is_visited() and not ResourceNodes.is_resource(n):
			return n
	return null


## 在 [param s] 的 [param node_id] 上开会话；返回会话，和「开的那一刻随机数是不是种子起点」
static func _open(s: RunState, node_id: int) -> Dictionary:
	var node := s.map.get_node(node_id)
	s.events._open_search(node)
	var sess := s.events.current_search
	var fresh := s.events._rng_for(node, "search").state
	return {"session": sess, "from_start": sess != null and sess.rng.state == fresh}


## 搜到 [param upto] 次或遭遇为止，记录追加到 [param out]；返回神赐版件数
static func _dig_to(sess: SearchSession, upto: int, out: Array[String]) -> int:
	var blessed := 0
	while sess != null and sess.active and sess.searches_done < upto and sess.can_search():
		var res := sess.search()
		out.append(_record(sess, res))
		for raw in sess.last_new:
			blessed += 1 if (raw as ItemInstance).def.is_blessed() else 0
		if not sess.encounter.is_empty():
			break
	return blessed


## 一种走法。[param mode]：&"plain" 连搜、&"reload" 存读、&"drop" 丢会话、&"legacy" 存读时把存档改成开入口前的旧档
## （删掉 build_sample 和两个随机数键）。返回 {seq, keys_before, keys_after, from_start, build_sample, blessed}
static func _scope_walk(c: TestSupport.Content, run_seed: int, on: Variant, mode: StringName, faith: StringName = &"earth", bless: float = -1.0) -> Dictionary:
	var s := _begin(c, run_seed, on, faith)
	if s == null:
		return {}
	var sr := s.node_rules.search
	var kept := [sr.bless_chance, sr.bless_chance_active]     # 规则是共享资源：用完还原
	if bless >= 0.0:
		sr.bless_chance = bless
		sr.bless_chance_active = bless
	var node := _first_search(s)
	if node == null:
		s.dispose()
		return {}
	var seq: Array[String] = []
	var o := _open(s, node.id)
	var blessed := _dig_to(o["session"], 1, seq)
	var out := {"node": node.id, "keys_before": _keys(s), "from_start": true}
	if mode != &"plain" and (o["session"] as SearchSession).encounter.is_empty():
		if mode == &"drop":
			s.events.current_search = null
		else:
			var d := s.to_dict()
			if mode == &"legacy":
				d.erase("build_sample")
				for id in s.map.node_ids():
					for k in RNG_KEYS:
						s.map.get_node(id).content.erase(k)
				d = s.to_dict()
				d.erase("build_sample")
			var text := JSON.stringify(d, "  ", false)
			s.dispose()
			s = RunSave.from_text(text, c.items, c.enemies, c.sets)
			if s == null:
				return {}
			if bless >= 0.0 and s.node_rules.search != sr:     # 读回来的局另有一份规则（不是同一个资源）：同样调，用完同样还原
				var sr2 := s.node_rules.search
				kept.append_array([sr2, sr2.bless_chance, sr2.bless_chance_active])
				sr2.bless_chance = bless
				sr2.bless_chance_active = bless
		o = _open(s, node.id)
		out["from_start"] = o["from_start"]
	blessed += _dig_to(o["session"], 3, seq)
	out["seq"] = seq
	out["keys_after"] = _keys(s)
	out["build_sample"] = s.build_sample
	out["resume"] = s.events.resume_search_rng
	out["blessed"] = blessed
	sr.bless_chance = kept[0]
	sr.bless_chance_active = kept[1]
	if kept.size() > 2:
		(kept[2] as SearchRules).bless_chance = kept[3]
		(kept[2] as SearchRules).bless_chance_active = kept[4]
	s.dispose()
	return out


const SCOPE_SEEDS := [16, 21, 38]


static func run_rng_scope(t: TestCase) -> void:
	t.begin("P04-5 返修 · A3 范围（Codex 196e8d143 第 1 条）：只有开了入口的新局记、接着用搜索 / 神赐随机数；关入口、试玩切片、机关沙漏、序章两段和开入口前的旧档照旧——不写节点键，读档后新会话从种子起点抽，和改动前一样（= 内存里丢掉会话再开）")
	var formal := _content("free_mode")
	Formal.hold_later(formal.items)     # 固定种子：后来才进随机池的道具先拿掉
	var cases := [
		{"name": "正式废墟·开入口", "c": formal, "on": true},
		{"name": "正式废墟·关入口", "c": formal, "on": false},
		{"name": "试玩切片", "c": _content("slice_ruins"), "on": null},
		{"name": "机关沙漏", "c": _content("clockwork_hourglass"), "on": null},
		{"name": "序章", "c": _content("prologue"), "on": null},
		{"name": "序章第二段", "c": _content("prologue_2"), "on": null},
	]
	for cs in cases:
		var c: TestSupport.Content = cs["c"]
		var opened: bool = cs["on"] == true
		if cs["on"] == null:
			t.check(not c.chapter.build_sample, "%s：章节配置没开入口" % cs["name"])
		var walked := 0
		for run_seed in SCOPE_SEEDS:
			var plain := _scope_walk(c, run_seed, cs["on"], &"plain")
			var reload := _scope_walk(c, run_seed, cs["on"], &"reload")
			var drop := _scope_walk(c, run_seed, cs["on"], &"drop")
			if plain.is_empty() or reload.is_empty() or drop.is_empty():
				continue
			walked += 1
			var tag := "%s 种子 %d 点 %d" % [cs["name"], run_seed, int(plain["node"])]
			print("[p04-scope] %s 连搜 %s | 存读 %s | 丢会话 %s | 键 %s" % [tag, plain["seq"], reload["seq"], drop["seq"], reload["keys_after"]])
			t.eq(bool(reload["resume"]), opened, "%s：读回后接着抽的开关 = 入口开关" % tag)
			if opened:
				t.check((reload["keys_after"] as Array).has("%d:%s" % [int(plain["node"]), SearchSession.RNG_KEY]), "%s：记了搜索随机数" % tag)
				t.eq(reload["seq"], plain["seq"], "%s：存读后逐条和连搜一样" % tag)
				t.eq(drop["seq"], plain["seq"], "%s：丢会话再开也一样" % tag)
				if (plain["seq"] as Array).size() > 1:
					t.check(not bool(reload["from_start"]), "%s：读回后会话接着上次的随机数（不从起点）" % tag)
			else:
				t.eq(plain["keys_after"], [] as Array[String], "%s：连搜不写节点键" % tag)
				t.eq(reload["keys_before"], [] as Array[String], "%s：存档前没有节点键" % tag)
				t.eq(reload["keys_after"], [] as Array[String], "%s：读回再搜也不写" % tag)
				t.check(bool(reload["from_start"]), "%s：读回后新会话从种子起点抽（改动前的行为）" % tag)
				t.eq(reload["seq"], drop["seq"], "%s：存读逐条 = 丢会话再开（改动前读档的效果）" % tag)
		t.check(walked > 0, "%s：跑到了（%d 个种子）" % [cs["name"], walked])
	# 开入口前存的旧档：存档里没有 build_sample 和两个随机数键 → 读成没开，照旧
	var legacy_walked := 0
	for run_seed in SCOPE_SEEDS:
		var old := _scope_walk(formal, run_seed, true, &"legacy")
		if old.is_empty():
			continue
		legacy_walked += 1
		var tag := "旧档 种子 %d 点 %d" % [run_seed, int(old["node"])]
		print("[p04-scope] %s 存读 %s | 键 %s" % [tag, old["seq"], old["keys_after"]])
		t.check(not bool(old["build_sample"]), "%s：读成没开入口" % tag)
		t.check(not bool(old["resume"]), "%s：不接着抽" % tag)
		t.check(bool(old["from_start"]), "%s：读回后从种子起点抽" % tag)
		t.eq(old["keys_after"], [] as Array[String], "%s：之后再搜也不写节点键" % tag)
	t.check(legacy_walked > 0, "旧档跑到了（%d 个种子）" % legacy_walked)
	# 真消耗神赐随机数的新版路径：开入口、激活大地，神赐概率临时调到 0.5，让序列里真有赐福版
	var blessed := 0
	for run_seed in SCOPE_SEEDS:
		var plain := _scope_walk(formal, run_seed, true, &"plain", &"earth", 0.5)
		var reload := _scope_walk(formal, run_seed, true, &"reload", &"earth", 0.5)
		if plain.is_empty() or reload.is_empty():
			continue
		var tag := "神赐 种子 %d 点 %d" % [run_seed, int(plain["node"])]
		print("[p04-scope] %s 连搜 %s | 存读 %s | 赐福版 %d | 键 %s" % [tag, plain["seq"], reload["seq"], int(plain["blessed"]), reload["keys_after"]])
		t.check((reload["keys_after"] as Array).has("%d:%s" % [int(plain["node"]), NodeEvents.BLESS_RNG_KEY]), "%s：记了神赐随机数" % tag)
		t.eq(reload["seq"], plain["seq"], "%s：存读后逐条（含赐福版）和连搜一样" % tag)
		t.eq(int(reload["blessed"]), int(plain["blessed"]), "%s：赐福版件数一样" % tag)
		blessed += int(plain["blessed"])
	t.check(blessed > 0, "序列里真有赐福版（%d 件）" % blessed)
