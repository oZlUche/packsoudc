## QA-Enemy-Preview-UID（#1640 裁定 B）：看敌情（地图浮窗 [method NodeTooltip.text_for]、旧摘要 [method EnemyKit.summary]）
## 只读，不占正式物品编号 —— 不看、首次看、20 次移开再移入、换点看，之后下一件真实物品的编号都一样；
## 预览棋盘用独立编号（同盘唯一、顺序稳定），摆位、朝向、品质、充能与读数和正式重建一致。真打照旧取正式编号
extends RefCounted


static func _run(c: TestSupport.Content, seed_: int) -> RunState:
	var run := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets)
	if run == null:
		return null
	if run.phase == RunState.Phase.PICK_SPAWN:
		for id in run.map.node_ids():
			if run.map.get_node(id).type == &"spawn" and run.pick_spawn(id):
				break
	return run


## 带敌人、看得见情报的点（至少 [param want] 个；不够返回已有的）
static func _enemy_nodes(run: RunState, want: int = 2) -> Array[int]:
	var out: Array[int] = []
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		if EnemyKit.has_enemy(node.content) and not NodeTooltip.hides_enemy(run, node):
			out.append(id)
			if out.size() >= want:
				break
	return out


## 一局里能拿来比的东西：存档、钱包、倒计时、随机流计数
static func _fingerprint(run: RunState) -> String:
	return JSON.stringify(run.to_dict())


## 一次「看」：浮窗文字 + 旧摘要（地图屏两处入口调的就是这两个）
static func _look(run: RunState, id: int) -> String:
	var node := run.map.get_node(id)
	return NodeTooltip.text_for(run, run.chapter, node) + EnemyKit.summary(node.content, run.enemies, run.pool, run.items)


static func run_hover_keeps_uid(t: TestCase) -> void:
	t.begin("QA-Enemy-Preview-UID · 首次看、20 次移开再移入、换点看，都不推进正式编号，局面与存档不变")
	var c := TestSupport.load_content("free_mode")
	var checked := 0
	for seed_ in [38, 7, 19, 101]:
		var run := _run(c, seed_)
		if run == null:
			continue
		var ids := _enemy_nodes(run, 2)
		if ids.is_empty():
			continue
		var base := ItemInstance._next_uid
		var snap := _fingerprint(run)
		var first := _look(run, ids[0])
		t.check(first != "", "种子 %d：点 %d 有浮窗文字" % [seed_, ids[0]])
		t.eq(ItemInstance._next_uid, base, "种子 %d：首次查看不推进编号" % seed_)
		for i in 20:
			_look(run, ids[0])
		t.eq(ItemInstance._next_uid, base, "种子 %d：20 次移开再移入不推进编号" % seed_)
		if ids.size() > 1:
			_look(run, ids[1])
			t.eq(ItemInstance._next_uid, base, "种子 %d：换到点 %d 再看不推进编号" % [seed_, ids[1]])
		t.eq(_look(run, ids[0]), first, "种子 %d：再看一次文字不变" % seed_)
		t.eq(_fingerprint(run), snap, "种子 %d：存档、钱包、倒计时、随机流不变" % seed_)
		var next := ItemInstance.create(c.items.get_def(&"ale"))
		t.eq(next.uid, base, "种子 %d：下一件真实物品拿到的正是看之前的下一个编号" % seed_)
		checked += 1
	t.check(checked >= 2, "至少两个种子有看得见的敌人（%d）" % checked)


static func run_preview_board_matches(t: TestCase) -> void:
	t.begin("QA-Enemy-Preview-UID · 预览棋盘独立编号、同盘唯一、顺序稳定；摆位与读数和正式重建一致")
	var c := TestSupport.load_content("free_mode")
	var boards := 0
	for seed_ in [38, 7, 19, 101, 5]:
		var run := _run(c, seed_)
		if run == null:
			continue
		for id in _enemy_nodes(run, 4):
			var content: Dictionary = run.map.get_node(id).content
			var base := ItemInstance._next_uid
			var pv := EnemyKit.board_of(content, run.items, true, true)
			t.eq(ItemInstance._next_uid, base, "种子 %d 点 %d：预览棋盘不推进编号" % [seed_, id])
			var real := EnemyKit.board_of(content, run.items)
			t.eq(ItemInstance._next_uid, base + real.items().size(), "种子 %d 点 %d：正式重建照旧取正式编号" % [seed_, id])
			var pv_items: Array = pv.items()
			var real_items: Array = real.items()
			pv_items.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
			real_items.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
			t.eq(pv_items.size(), real_items.size(), "种子 %d 点 %d：件数一样" % [seed_, id])
			var seen := {}
			var same := true
			for i in mini(pv_items.size(), real_items.size()):
				var p: ItemInstance = pv_items[i]
				var r: ItemInstance = real_items[i]
				seen[p.uid] = true
				t.check(ItemInstance.is_preview_uid(p.uid), "预览编号在独立区间：%d" % p.uid)
				t.check(not ItemInstance.is_preview_uid(r.uid), "正式编号不在预览区间：%d" % r.uid)
				if p.def != r.def or p.origin != r.origin or p.rotation != r.rotation or p.quality() != r.quality() or p.state != r.state:
					same = false
			t.eq(seen.size(), pv_items.size(), "种子 %d 点 %d：预览编号同盘唯一" % [seed_, id])
			t.check(same, "种子 %d 点 %d：同序逐件的道具、位置、朝向、品质、充能一样" % [seed_, id])
			var again := EnemyKit.board_of(content, run.items, true, true)
			var uids_a: Array = pv_items.map(func(x: ItemInstance) -> int: return x.uid)
			var again_items: Array = again.items()
			again_items.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool: return a.uid < b.uid)
			var origins_a: Array = pv_items.map(func(x: ItemInstance) -> Vector2i: return x.origin)
			t.eq(again_items.map(func(x: ItemInstance) -> int: return x.uid), uids_a, "种子 %d 点 %d：再建一次编号一样（稳定）" % [seed_, id])
			t.eq(again_items.map(func(x: ItemInstance) -> Vector2i: return x.origin), origins_a, "种子 %d 点 %d：再建一次位置一样" % [seed_, id])
			var sp := EnemyKit.spec_of(content, run.enemies, run.pool, run.items, true)
			var sr := EnemyKit.spec_of(content, run.enemies, run.pool, run.items)
			if sp != null and sr != null:
				t.eq(sp.max_hp_int(), sr.max_hp_int(), "种子 %d 点 %d：预览生命 = 正式编译" % [seed_, id])
				t.eq("%.3f" % sp.rough_dps(), "%.3f" % sr.rough_dps(), "种子 %d 点 %d：预览 DPS = 正式编译" % [seed_, id])
			boards += 1
	t.check(boards >= 4, "比过的敌人棋盘够多（%d）" % boards)


static func run_no_enemy_and_hidden(t: TestCase) -> void:
	t.begin("QA-Enemy-Preview-UID · 无敌人的点、看不清的点浮窗同样不推进编号")
	var c := TestSupport.load_content("free_mode")
	var run := _run(c, 38)
	if run == null:
		t.check(false, "开局")
		return
	var base := ItemInstance._next_uid
	var plain := 0
	for id in run.map.node_ids():
		var node := run.map.get_node(id)
		NodeTooltip.text_for(run, run.chapter, node)
		if not EnemyKit.has_enemy(node.content):
			plain += 1
	t.check(plain > 0, "图上有无敌人的点")
	t.eq(ItemInstance._next_uid, base, "全图每个点看一遍不推进编号")


static func run_prebattle_reads(t: TestCase) -> void:
	t.begin("QA-Enemy-Preview-UID r2 · 战前准备屏连读敌盘与读数不占正式编号；开战照旧取正式编号")
	var c := TestSupport.load_content("free_mode")
	var checked := 0
	for seed_ in [38, 7, 19, 101, 5]:
		var run := _run(c, seed_)
		if run == null:
			continue
		run.events.pause_before_battle = true
		var to := -1
		for id in run.travel.available_moves():
			var node := run.map.get_node(id)
			if EnemyKit.has_enemy(node.content) and NodeEvents.is_regular(NodeEvents.effective_type(node)):
				to = id
				break
		if to < 0 or not run.step_to(to) or run.events.pending_battle.is_empty():
			continue
		var content: Dictionary = run.events.pending_battle["content"]
		var base := ItemInstance._next_uid
		var boards: Array = []
		for i in 3:
			boards.append(run.events.pending_battle_board())
			run.events.pending_battle_spec()
		t.eq(ItemInstance._next_uid, base, "种子 %d 点 %d：连读三次敌盘与读数不推进编号" % [seed_, to])
		var b0 := boards[0] as GridInventory
		var uids: Array = b0.items().map(func(x: ItemInstance) -> int: return x.uid)
		t.check(not uids.is_empty() and uids.all(func(u: int) -> bool: return ItemInstance.is_preview_uid(u)), "种子 %d：战前敌盘是预览编号" % seed_)
		t.eq((boards[2] as GridInventory).items().map(func(x: ItemInstance) -> int: return x.uid), uids, "种子 %d：重读编号稳定" % seed_)
		var sp := run.events.pending_battle_spec()
		var sr := EnemyKit.spec_of(content, run.enemies, run.events.pool, run.items)
		t.eq([sp.max_hp_int(), "%.3f" % sp.rough_dps()], [sr.max_hp_int(), "%.3f" % sr.rough_dps()], "种子 %d：战前读数 = 正式编译" % seed_)
		var after_real := ItemInstance._next_uid
		t.eq(after_real - base, b0.items().size(), "种子 %d：对照：正式编译照旧取 %d 个正式编号" % [seed_, b0.items().size()])
		t.check(run.events.start_pending_battle(), "种子 %d：开战" % seed_)
		t.check(ItemInstance._next_uid > after_real, "种子 %d：真打照旧取正式编号（%d → %d）" % [seed_, after_real, ItemInstance._next_uid])
		checked += 1
	t.check(checked >= 2, "至少两个种子停在战前（%d）" % checked)
