## MOD-130 切换按点暂存后的实物归属（[Mod130Custody] [Mod130Run]），真实 RunState（free_mode）两节点往返：
## 开着存、走开再回（落点、斜度、不重播落地）；先存再关（旧件照取、新件遗留在该点）；关时遗留再重开（回去照取）；
## 同名异件分得开；回调重入停；同一 UID 两处 = 冲突，先停这次交接、不删不带走；取走后两轮存读；切换不跨点、不复制。
extends RefCounted

const M := preload("res://core/run/mod_130/mod130_custody.gd")
const Run := preload("res://core/run/mod_130/mod130_run.gd")


static func _start(c: TestSupport.Content, flags: Dictionary = {}) -> RunState:
	for seed_ in range(1, 60):
		var s := RunState.start(c.chapter, seed_, c.items, c.enemies, c.sets, [&"bag_leather"] as Array[StringName], {},
			[] as Array[StringName], null, [], null, {}, &"", {RunState.SWITCH_INPUT: flags})
		if s != null:
			s.pick_spawn(s.map.entry_ids[0])
			return s
	return null


static func _sword(c: TestSupport.Content) -> ItemInstance:
	return ItemInstance.create(c.items.get_def(&"shortsword"))


static func _drop(s: RunState, inst: ItemInstance, spot: Vector2, tilt: float = 0.0) -> void:
	s.storage.insert(inst, -1, spot)
	if tilt != 0.0:
		s.storage.set_tilt(inst.uid, tilt)


static func _go(k: Mod130Custody, to: int) -> Dictionary:
	k.run.events.pending = {}
	k.run.events.pending_battle = {}
	return k.go(to)


static func _ends(s: RunState) -> Array:
	return [s.travel.current_id, s.travel.available_moves()[0]]


static func _where(rows: Array, uid: int) -> Array:
	return rows.filter(func(r: Dictionary) -> bool: return int(r["uid"]) == uid).map(func(r: Dictionary) -> String: return "%s@%d" % [r["where"], r["node"]])


static func run_round_trip(t: TestCase) -> void:
	t.begin("MOD-130 · 开着暂存往返：离点存在原点、回来从暂存取回；UID、落点、斜度一致，不重播落地，出现一次")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var k := M.new(s, "S1")
	var ab := _ends(s)
	var x := _sword(c)
	_drop(s, x, Vector2(0.25, 0.5), 0.3)
	var spot: Array = k.ledger().filter(func(r: Dictionary) -> bool: return r["uid"] == x.uid)[0]["spot"]
	var r1 := _go(k, ab[1])
	t.eq([r1["ok"], r1["left"]], [true, [{"uid": x.uid, "where": M.AT_STASH, "node": ab[0]}]], "leave: stored at %d" % ab[0])
	t.eq(_where(k.ledger(), x.uid), ["stash@%d" % ab[0]], "ledger: only in the stash at the start point")
	var r2 := _go(k, ab[0])
	var back: Dictionary = r2["back"][0]
	t.eq([r2["ok"], back["uid"], back["from"], back["replay_landing"], back["spot"], back["tilt"], back["same_spot"]],
		[true, x.uid, M.AT_STASH, false, spot, 0.3, true], "back: same uid, spot, tilt; no landing replay")
	t.eq([k.counts()[x.uid], k.conflicts(), k.book["moves"].size()], [1, [], 2], "one occurrence, no conflict, two receipts")
	s.dispose()


static func run_pause_cycle(t: TestCase) -> void:
	t.begin("MOD-130 · 先存再关：旧件照取、关时新件遗留在离开的点；遗留再重开：回去照取；切换不跨点、不复制")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var k := M.new(s, "S1")
	var ab := _ends(s)
	var a: int = ab[0]
	var b: int = ab[1]
	var old := _sword(c)
	_drop(s, old, Vector2(0.2, 0.2))
	_go(k, b)
	t.check(s.set_module_enabled(NodeStorageModule.ID, false) and not k.storing(), "pause node storage at %d" % b)
	var loose := _sword(c)
	_drop(s, loose, Vector2(0.7, 0.4), -0.2)
	var r := _go(k, a)
	t.eq([r["left"], r["back"].map(func(e: Dictionary) -> Array: return [e["uid"], e["from"], e["replay_landing"]])],
		[[{"uid": loose.uid, "where": M.AT_KEPT, "node": b}], [[old.uid, M.AT_STASH, false]]], "paused: old one taken back from stash, new one kept at %d" % b)
	t.eq([_where(k.ledger(), old.uid), _where(k.ledger(), loose.uid)], [["ground@%d" % a], ["kept@%d" % b]], "ledger after the paused trip")
	t.check(s.set_module_enabled(NodeStorageModule.ID, true) and k.storing(), "resume at %d" % a)
	t.eq([_where(k.ledger(), loose.uid), k.counts().values().max()], [["kept@%d" % b], 1], "resume does not pull the kept one over (no cross-point move, no copy)")
	var r2 := _go(k, b)
	t.eq([r2["left"], r2["back"].map(func(e: Dictionary) -> Array: return [e["uid"], e["from"], e["same_spot"]])],
		[[{"uid": old.uid, "where": M.AT_STASH, "node": a}], [[loose.uid, M.AT_KEPT, true]]], "reopened: the kept one comes back at %d, the old one stored again at %d" % [b, a])
	t.eq([k.conflicts(), k.counts().size(), k.counts().values().max()], [[], 3, 1], "bag + two swords, each once")
	s.dispose()


static func run_same_name(t: TestCase) -> void:
	t.begin("MOD-130 · 同名异件：两把短剑分开记、分开回来；关着离开时两件都遗留在同一点")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var k := M.new(s, "S1")
	var ab := _ends(s)
	var x := _sword(c)
	var y := _sword(c)
	_drop(s, x, Vector2(0.1, 0.1))
	_drop(s, y, Vector2(0.9, 0.9))
	s.set_module_enabled(NodeStorageModule.ID, false)
	var r := _go(k, ab[1])
	t.eq(r["left"].map(func(e: Dictionary) -> Array: return [e["uid"], e["where"]]), [[x.uid, M.AT_KEPT], [y.uid, M.AT_KEPT]], "both kept, by uid")
	var r2 := _go(k, ab[0])
	var spots := {}
	for e in r2["back"]:
		spots[e["uid"]] = e["spot"]
	t.eq([spots.size(), spots[x.uid], spots[y.uid]], [2, [0.1, 0.1], [0.9, 0.9]], "both back, each on its own spot")
	s.dispose()


static func run_conflict_reentry(t: TestCase) -> void:
	t.begin("MOD-130 · 同一 UID 两处 = 冲突：先停交接，不走、不删、不带走；回调里再走一步被拦")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var k := M.new(s, "S1")
	var ab := _ends(s)
	var x := _sword(c)
	_drop(s, x, Vector2(0.3, 0.3))
	_go(k, ab[1])
	s.set_module_enabled(NodeStorageModule.ID, false)
	var z := _sword(c)
	_drop(s, z, Vector2(0.6, 0.6))
	_go(k, ab[0])
	var mod := s.modules[NodeStorageModule.ID] as NodeStorageModule
	var dup: ItemInstance = s.ground_kept.nodes[ab[1]][0]
	mod.nodes[ab[1]] = [dup]     # 坏档：同一件同时记在暂存与遗留
	var before := k.ledger()
	var r := _go(k, ab[1])
	t.eq([r["ok"], r["why"], r["conflicts"], s.travel.current_id], [false, M.X_CONFLICT, [{"uid": z.uid, "at": ["stash@%d" % ab[1], "kept@%d" % ab[1]]}], ab[0]],
		"conflict found before moving: handoff stopped, still at %d" % ab[0])
	t.eq(k.ledger(), before, "nothing removed, nothing carried")
	mod.nodes.erase(ab[1])
	var again := [{}]
	s.arrived.connect(func(_id: int, _first: bool): again[0] = k.go(ab[0]), CONNECT_ONE_SHOT)
	var r2 := _go(k, ab[1])
	t.eq([r2["ok"], again[0].get("why"), s.travel.current_id, k.counts()[z.uid]], [true, M.X_BUSY, ab[1], 1], "re-entry from the arrival callback refused")
	s.dispose()


static func run_load(t: TestCase) -> void:
	t.begin("MOD-130 · 取走后存读两轮：背包一件、原点清空、遗留跟存档；读档后回去照取，出现一次")
	var c := TestSupport.load_content("free_mode")
	var s := _start(c)
	var k := M.new(s, "S1")
	var ab := _ends(s)
	var x := _sword(c)
	var y := _sword(c)
	_drop(s, x, Vector2(0.4, 0.4))
	_go(k, ab[1])
	s.set_module_enabled(NodeStorageModule.ID, false)
	_drop(s, y, Vector2(0.5, 0.2), 0.15)
	_go(k, ab[0])
	s.storage.remove(x.uid)
	t.check(s.board.try_add(x, true), "take the stored sword into the bag")
	var cur := s
	var kk := k
	var view := k.ledger()
	for rnd in 2:
		var text := RunSave.to_text(cur)
		var back := RunSave.from_text(text, c.items, c.enemies, c.sets, null, {"node_storage": false})
		var k2 := M.new(back, "S1", Run.restore(JSON.parse_string(JSON.stringify(Run.save(kk.book)))))
		t.eq([k2.ledger(), k2.conflicts(), k2.book["moves"].size()], [view, [], 2], "round %d: same ledger after load" % (rnd + 1))
		cur = back
		kk = k2
	var r := _go(kk, ab[1])
	var got: Array = r["back"].map(func(e: Dictionary) -> Array: return [e["uid"], e["from"], e["spot"], e["tilt"]])
	t.eq([got, _where(kk.ledger(), x.uid), kk.counts()[y.uid]], [[[y.uid, M.AT_KEPT, [0.5, 0.2], 0.15]], ["bag@-1"], 1], "after two loads: kept one back with spot and tilt, taken one stays in the bag")
	t.eq(Run.restore({}), M.fresh_book(), "old save: empty book")
	s.dispose()
	cur.dispose()
