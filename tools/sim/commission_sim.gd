## COMM-EVEN-01：一趟出征平均遇得到什么 —— 各种点、各种仗、翻出来的每一种东西。委托和纸条要几趟办得成，照这份算：
##   godot --headless --path . --script res://tools/sim/commission_sim.gd -- <每张图几局> <输出 jsonl> [章节，逗号隔开] [从第几局起] [带着哪些科技，如 hauling=3,board_rows=2]
## 机器人和 [code]encumbrance_sim.gd[/code] 一样走；仗当打赢了，不看输赢。每局一行，
## 接着用 [code]tools/sim/commission_table.gd[/code] 出大表
extends "res://tools/sim/encumbrance_sim.gd"

var _seen := {}
var _run_now: RunState = null
var _foes := {}
var _fought := {}
## 资源点按那一种分开记：{矿点…: {"n": 搜过几个, "items": {道具: 件数}}}；"" = 别处来的
var _by := {}
var _searched := {}
## PURSE-01：这批局带着哪些科技 {id: 级}
var _have := {}
var _techs: Array = []


func _main() -> void:
	var args := OS.get_cmdline_user_args()
	var want := String(args[2]).split(",", false) if args.size() > 2 else PackedStringArray()
	var from := int(args[3]) if args.size() > 3 else 0
	c = TestSupport.load_content("free_mode", ["buffs", "events", "faiths", "recipes", "loadouts", "characters", "hunter_defs", "difficulties", "meta_rules"])
	difficulty = c.difficulties[0]
	if args.size() > 4:
		_techs = ContentPaths.load_typed(ContentPaths.TECHS, TechDef)
		for part in String(args[4]).split(",", false):
			_have[part.get_slice("=", 0)] = int(part.get_slice("=", 1))
	out_file = FileAccess.open(String(args[1]), FileAccess.WRITE)
	var kit: LoadoutDef = c.loadouts.filter(func(l: LoadoutDef) -> bool: return l.id == &"standard")[0]
	var who: Array = c.characters.filter(func(x: CharacterDef) -> bool: return x.id in [&"marcus", &"brutus", &"andreus"])
	for ch: ChapterDef in GameFlow.load_chapters():
		if ch.main_role == &"" or ch.profile != &"" or (not want.is_empty() and not String(ch.id) in want):
			continue
		c.chapter = ch
		for i in range(from, from + int(args[0])):
			var seed_ := 1000 + i * 7919
			rng.seed = seed_ * 31 + 7
			_seen = {}
			_foes = {}
			_fought = {}
			_by = {}
			_searched = {}
			_run_now = null
			var rec := _one_run(StringName(String(ch.map_source.scale_options()[0]["id"])), who[i % who.size()], kit, seed_)
			var row := {"chapter": String(ch.id), "seed": seed_, "steps": rec.get("steps", 0), "out": rec.get("extracted", false), "why": "%s %s" % [rec.get("error", rec.get("why", "")), rec.get("reason", "")], "nodes": rec.get("nodes", {}),
				"seen": _seen, "home": (rec.get("items", []) as Array).map(func(x: Array) -> String: return x[0]), "worth": _worth(rec.get("items", [])), "coins": _run_now.wallet.balance if _run_now != null and _run_now.wallet != null else 0,
				"load": [_run_now.carry_weight(), _run_now.carry_capacity()] if _run_now != null else [], "insight": ScoreRules.load_rules().insight_for(int(rec.get("score", 0))), "foes": _foes, "by": _by, "map": _census()}
			out_file.store_line(JSON.stringify(row))
			out_file.flush()
			print("[sim] ", ch.id, " ", i, " ", row["steps"], " ", row["nodes"])
	out_file.close()
	quit(0)


func _prepare(f: GameFlow) -> void:
	if _have.is_empty():
		return
	f.tech_defs.assign(_techs)
	f.meta.tech_levels = _have.duplicate()
	f.derive_techs()


## 带回家的每件在集市卖多少，和 [code]home[/code] 一一对应（PURSE-01）
func _worth(got: Array) -> Array:
	return got.map(func(x: Array) -> int:
		return MetaState.sell_price_of(ItemInstance.create(c.items.get_def(StringName(String(x[0]))))))


func _settle_one(f: GameFlow) -> void:
	_run_now = f.run
	if f.screen == GameFlow.Screen.PREBATTLE:
		var node := f.run.current_node()
		var kind := String(NodeEvents.effective_type(node))
		var foe := f.run.enemies.enemy(StringName(String((f.run.events.pending_battle.get("content", {}) as Dictionary).get("enemy", ""))))
		if _fought.has(node.id):
			super(f)
			return
		_fought[node.id] = true
		_foes[kind] = int(_foes.get(kind, 0)) + 1
		if foe != null and foe.species == &"beast":
			_foes["beast"] = int(_foes.get("beast", 0)) + 1
	super(f)


func _pick(run: RunState, src: ItemContainer) -> void:
	var node := run.current_node()
	var kind := ResourceNodes.kind_of(node)
	var row: Dictionary = _by.get_or_add(kind, {"n": 0, "items": {}})
	if not _searched.has([node.id, kind]):
		_searched[[node.id, kind]] = true
		row["n"] += 1
	for it: ItemInstance in src.items() if src != null else []:
		var id := String(it.def.id)
		_seen[id] = int(_seen.get(id, 0)) + 1
		row["items"][id] = int(row["items"].get(id, 0)) + 1
	super(run, src)


## 图上每种点有几个、走过几个、专门去最近的那个要多绕几步
func _census() -> Dictionary:
	var out := {}
	var run := _run_now
	if run == null:
		return out
	var all: Array = run.map.nodes.values()
	for n: MapNode in all:
		var t := "resource" if ResourceNodes.is_resource(n) else String(NodeEvents.effective_type(n))
		var row: Dictionary = out.get_or_add(t, {"all": 0, "been": 0, "near": -1})
		row["all"] += 1
		var near := 999
		if n.state == MapNode.State.VISITED:
			row["been"] += 1
			near = 0
		else:
			var dist := MapNavigator.distance_map(run.map, n.id)
			for m: MapNode in all:
				if m.state == MapNode.State.VISITED and dist.has(m.id):
					near = mini(near, int(dist[m.id]))
		if near < 999 and (int(row["near"]) < 0 or near < int(row["near"])):
			row["near"] = near
	return out
