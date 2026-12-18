## MOD-201 双侧地图选出生点与撤离点重标（[Mod201Spawn] [Mod201Run]），真实 RunState.start（机关沙漏 = 两头出生的格阵；自由模式 = 单侧）：
## 两端分别开局，预演只读、提交调原 pick_spawn 一次，与另一份同种子的局直接 pick_spawn 逐点比类型、费用、关闭时点；
## 无付费难度（A5）、档案章、关倒计时关闭、重复提交、换图、重启；钱与步数不动，错误入口不改图，旧标记清掉。
extends RefCounted

const P := preload("res://core/run/mod_201/mod201_spawn.gd")
const HOURGLASS := "res://data/chapters/clockwork_hourglass.tres"


static func _c() -> TestSupport.Content:
	return TestSupport.load_content("free_mode")


static func _hourglass() -> ChapterDef:
	return load(HOURGLASS) as ChapterDef


static func _diff(level: int) -> DifficultyDef:
	for d in GameFlow.load_difficulties():
		if (d as DifficultyDef).level == level:
			return d
	return null


static func _start(c: TestSupport.Content, ch: ChapterDef, sd: int, diff: DifficultyDef = null, funds := 0) -> RunState:
	return RunState.start(ch, sd, c.items, c.enemies, c.sets, [] as Array[StringName], {}, [] as Array[StringName], null, [], diff, {}, &"", {}, funds)


## 同种子两局：一局走 MOD-201，一局直接原 pick_spawn；比整张图（逐点 + 入口 + 路线 + 侵蚀方向）
static func _pair(t: TestCase, c: TestSupport.Content, ch: ChapterDef, sd: int, entry_at: int, diff: DifficultyDef, tag: String) -> Dictionary:
	var a := _start(c, ch, sd, diff, 40)
	var b := _start(c, ch, sd, diff, 40)
	var e := int(a.map.entry_ids[entry_at])
	var st := P.map_stamp(a)
	var before := P.rows(a.map)
	var look := P.look(a, e)
	t.check(bool(look["ok"]), tag + "：预演")
	t.eq([P.map_stamp(a), JSON.stringify(P.rows(a.map)), a.phase], [st, JSON.stringify(before), RunState.Phase.PICK_SPAWN], tag + "：预演只读（图、阶段不动）")
	var book := P.new_book()
	var r := P.commit(a, book, look["ticket"], "p1")
	t.eq(r["why"], "", tag + "：提交")
	t.check(b.pick_spawn(e), tag + "：原 pick_spawn")
	t.eq(JSON.stringify(a.map.to_dict()), JSON.stringify(b.map.to_dict()), tag + "：整张图与原入口一样")
	t.eq(JSON.stringify(look["after"]), JSON.stringify(P.rows(b.map)), tag + "：预演逐点 = 原结果")
	t.eq([a.wallet.balance, a.travel.clock.total, a.phase, a.travel.current_id], [b.wallet.balance, b.travel.clock.total, b.phase, b.travel.current_id], tag + "：钱、步数、阶段、站位同原")
	t.eq([a.wallet.balance, a.travel.clock.total], [40, 0], tag + "：不扣钱、不推进步数")
	return {"a": a, "b": b, "look": look, "book": book, "entry": e, "r": r}


static func _extracts(map: MapGraph) -> Array:
	return P.rows(map).filter(func(x: Dictionary) -> bool: return String(x["type"]) == "extract")


static func run_two_sided(t: TestCase) -> void:
	t.begin("MOD-201 · 机关沙漏两端分别开局：同侧撤离点降为搜索点、对侧重标付费与过半关闭；与原 pick_spawn 逐点一样")
	var c := _c()
	var ch := _hourglass()
	t.check(ch != null, "机关沙漏在")
	for sd in [7, 31]:
		var probe := _start(c, ch, sd)
		t.check(bool(probe.map.layout_meta.get("two_sided", false)) and probe.map.entry_ids.size() >= 2, "两头出生：入口 %d 个" % probe.map.entry_ids.size())
		for at in [0, probe.map.entry_ids.size() - 1]:
			var tag := "种子 %d 入口 %d" % [sd, at]
			var p := _pair(t, c, ch, sd, at, null, tag)
			var a: RunState = p["a"]
			var row := int(a.map.get_node(int(p["entry"])).layout.get("row", 0))
			var ex := _extracts(a.map)
			t.check(not ex.is_empty() and ex.all(func(x: Dictionary) -> bool: return int(a.map.get_node(int(x["id"])).layout.get("row", -1)) != row), tag + "：撤离点只在对侧")
			t.check((p["look"]["changes"] as Array).any(func(x: Dictionary) -> bool: return String(x["from"]["type"]) == "extract" and String(x["to"]["type"]) == "search"), tag + "：同侧撤离点降为搜索点")
			t.check((p["look"]["changes"] as Array).any(func(x: Dictionary) -> bool: return String(x["from"]["type"]) == "spawn" and String(x["to"]["type"]) == "search"), tag + "：没挑的入口降为搜索点")
			t.eq(a.map.entry_ids, [int(p["entry"])] as Array[int], tag + "：入口只留这一个")
			var fees := ex.filter(func(x: Dictionary) -> bool: return int(x["fee"]) > 0).size()
			var closing := ex.filter(func(x: Dictionary) -> bool: return int(x["closes_at"]) >= 0).size()
			t.eq([fees >= 1, closing], [true, 1], tag + "：对侧有付费点、一个过半关闭点")
			t.eq(int(p["r"]["receipt"]["closing"]), CountdownModule.of(a).closing_extract_id(), tag + "：回执的关闭点 = 倒计时认的那个")


static func run_one_sided(t: TestCase) -> void:
	t.begin("MOD-201 · 单侧对照（自由模式）：只降入口，撤离点与标记不动；与原一样")
	var c := _c()
	var probe := _start(c, c.chapter, 11)
	t.check(not bool(probe.map.layout_meta.get("two_sided", false)), "单侧图")
	if probe.map.entry_ids.is_empty() or probe.phase != RunState.Phase.PICK_SPAWN:
		t.check(true, "自由模式自动站上出生点：没有可挑的（%d 个入口）" % probe.map.entry_ids.size())
		return
	var p := _pair(t, c, c.chapter, 11, 0, null, "单侧")
	var look: Dictionary = p["look"]
	t.check((look["changes"] as Array).all(func(x: Dictionary) -> bool: return String(x["from"]["type"]) == "spawn"), "只有入口在变")
	t.eq(JSON.stringify(_extracts(p["a"].map)), JSON.stringify(_extracts(probe.map)), "撤离点与标记原样")


static func run_exceptions(t: TestCase) -> void:
	t.begin("MOD-201 · 难度与章节例外原样取：无付费难度（A5）、档案章（A5 仍标付费）、关倒计时关闭；两端各一次与原一样")
	var c := _c()
	var five := _diff(5)
	t.check(five != null and five.no_paid_extract, "A5 = 不设付费撤离点")
	for at in [0, 1]:
		var p := _pair(t, c, _hourglass(), 13, at, five, "A5 入口 %d" % at)
		var ex := _extracts(p["a"].map)
		t.eq([ex.size(), ex.filter(func(x: Dictionary) -> bool: return int(x["fee"]) > 0).size()], [1, 0], "A5：只剩一个撤离点、无付费")
		t.check(bool(p["look"]["no_paid"]), "预演说明无付费难度")
	var arch: ChapterDef = _hourglass().duplicate()
	arch.profile = &"mod201_archive"
	var pa := _pair(t, c, arch, 13, 0, five, "档案章 A5")
	t.check(_extracts(pa["a"].map).any(func(x: Dictionary) -> bool: return int(x["fee"]) > 0), "档案章：A5 照标付费、不删撤离点")
	t.eq(String(pa["look"]["profile"]), "mod201_archive", "预演带章节例外")
	var quiet: ChapterDef = _hourglass().duplicate()
	quiet.closing_extract = false
	var pq := _pair(t, c, quiet, 13, 1, null, "关倒计时关闭")
	t.eq(_extracts(pq["a"].map).filter(func(x: Dictionary) -> bool: return int(x["closes_at"]) >= 0).size(), 0, "关倒计时关闭：没有过半关闭点")


static func run_repeat(t: TestCase) -> void:
	t.begin("MOD-201 · 重复提交、错误入口、换图、重启：同号 = 原回执；别的号 = taken；开局后 = 不在挑点；非入口不改图；旧预演过期；回执两轮存读")
	var c := _c()
	var ch := _hourglass()
	var p := _pair(t, c, ch, 21, 0, null, "开局")
	var a: RunState = p["a"]
	var book: Dictionary = p["book"]
	var look: Dictionary = p["look"]
	var st := P.map_stamp(a)
	t.eq([P.commit(a, book, look["ticket"], "p1")["why"], P.map_stamp(a)], [P.PREFIX + P.X_DONE, st], "同号重发：原回执，不动")
	t.eq(P.commit(a, book, look["ticket"], "p2")["why"], P.PREFIX + P.X_TAKEN, "这一版地图别的号：拦")
	var t2: Dictionary = look["ticket"].duplicate(true)
	t2["entry"] = -5
	t.eq(P.commit(a, book, t2, "p1")["why"], P.PREFIX + P.X_MISMATCH, "同号异单拒")
	t.eq(P.look(a, int(p["entry"]))["why"], P.PREFIX + P.X_PHASE, "开局后：不在挑点阶段")
	t.eq([a.wallet.balance, a.travel.clock.total], [40, 0], "重复提交不扣钱、不推进步数")
	var back := Mod201Run.round_trip(book)
	t.eq(JSON.stringify(Mod201Run.round_trip(back)), JSON.stringify(back), "两轮存读一致")
	t.eq(P.commit(a, back, look["ticket"], "p1")["why"], P.PREFIX + P.X_DONE, "读回后同号：原回执")
	t.eq(JSON.stringify(Mod201Run.restore({})), JSON.stringify(P.new_book()), "旧档没有 mod201：空本")
	# 错误入口：不改图
	var w := _start(c, ch, 21)
	var ws := P.map_stamp(w)
	var not_entry := -1
	for nid in w.map.node_ids():
		if not w.map.entry_ids.has(int(nid)):
			not_entry = int(nid)
			break
	t.eq([P.look(w, not_entry)["why"], P.map_stamp(w)], [P.PREFIX + P.X_NOT_ENTRY, ws], "非入口预演：拒，不改图")
	var bad: Dictionary = P.look(w, int(w.map.entry_ids[0]))["ticket"].duplicate(true)
	bad["entry"] = not_entry
	t.eq([P.commit(w, P.new_book(), bad, "w1")["why"], P.map_stamp(w), w.phase], [P.PREFIX + P.X_NOT_ENTRY, ws, RunState.Phase.PICK_SPAWN], "非入口提交：拒，不改图")
	# 换图：旧预演拿到另一张图上
	var other := _start(c, ch, 22)
	var old: Dictionary = P.look(w, int(w.map.entry_ids[0]))["ticket"]
	var os := P.map_stamp(other)
	t.eq([P.commit(other, P.new_book(), old, "x1")["why"], P.map_stamp(other)], [P.PREFIX + P.X_STALE, os], "换图：旧预演过期，不改图")
	w.map.version += 1
	t.eq(P.commit(w, P.new_book(), old, "w2")["why"], P.PREFIX + P.X_STALE, "同一局地图版本变了：过期")
	# 重启：新开一局（同章同种子）用同一本账，按新局号 + 新版本照常提交一次
	var again := _start(c, ch, 21, null, 40)
	again.run_id = a.run_id + "-restart" if a.run_id != "" else "restart"
	var l2 := P.look(again, int(again.map.entry_ids[0]))
	t.eq(P.commit(again, book, l2["ticket"], "p3")["why"], "", "重启：新局照常提交一次")
	t.eq(again.map.entry_ids.size(), 1, "重启那局只降一次")
