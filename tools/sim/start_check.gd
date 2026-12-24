## START-01：每名角色的开局，头三场普通、头一场精英赢几成。
##     godot --headless --path . --script res://tools/sim/start_check.gd -- [每格几局] [从第几局起] [只量哪几名，逗号隔开] [只量哪几套，逗号隔开；写 longsword+salve 就是临时配一套]
##
## 开局照出征页：随身的、借的、预设都用那一页自己的摆法；自带的包装不下时从包架再拿皮革包，最多两只，放得下整套为止。
## 摆法随机试 6 种，留试打最好的。安德烈乌斯头两场普通和精英各偷袭一次。
## 「自己」那一行 = 不带预设；身上没有武器的，再带仓库第一次发的那几件（standard）。
## 路上不捡东西，只升级：每次选牌都拿第一张。打的是这张魔法废墟里离出生点最近的三场普通、最近的一场精英，体力不扣。
## 每格一行 RAW：角色 预设 局数 头三场都赢 三场各赢 精英赢
extends CliTool

const Setup := preload("res://ui/game/setup_screen.gd")
const BAGS := 2
## 每一套试几种摆法
const TRIES := 6

var f: GameFlow
var sheet: Control
var started := false
var foes: Array = []
## 每种对手打了几场、赢了几场，最后各打一行 FOE
var by_foe := {}

## 抄下来的对手放哪
const COPY_DIR := "/tmp/start_foes"


## 出征页要进了场景树才建得起来，所以等第一帧
func run() -> void:
	pass


func tick(_delta: float) -> bool:
	if started:
		return true
	started = true
	_go()
	return false


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var runs := int(args[0]) if args.size() > 0 else 20
	var first := int(args[1]) if args.size() > 1 else 0
	var who := args[2].split(",", false) if args.size() > 2 else PackedStringArray()
	var kits := args[3].split(",", false) if args.size() > 3 else PackedStringArray()
	f = NodeTrial.new_flow("user://start_check")
	f.settings.battle_trace = false
	f.skip_prologue()
	f.playtest_all_characters = true
	f.meta.grant_unlock(&"main:free_mode")
	f.hunter_defs = {}
	var chapter := f.chapter_of(&"free_mode").duplicate() as ChapterDef
	chapter.departure_event = &""
	chapter.intro_event = &""
	sheet = Setup.new()
	sheet.flow = f
	sheet.font = ThemeDB.fallback_font
	sheet.screen = GameFlow.Screen.SETUP
	root.add_child(sheet)
	sheet.open({})
	for i in range(first, first + runs):
		foes.append(_copy_foes(chapter, 1000 + i * 7919))
	if kits.has("copy"):     # 只抄对手
		finish(0)
		return
	var small := user_map()
	var trial := chapter.on_fixed_map(small)
	trial.side_area = null
	var presets: Array = [null]
	presets.append_array(f.presets(chapter))
	for k in kits:     # 试一套没有的：道具 id 用 + 连起来
		if k.contains("+"):
			var one := LoadoutDef.new()
			one.id = StringName(k)
			for id in k.split("+", false):
				one.items.append(StringName(id))
			presets.append(one)
	for ch in f.characters_for(chapter):
		if not who.is_empty() and not who.has(String(ch.id)):
			continue
		for p: LoadoutDef in presets:
			var name := String(p.id).trim_prefix("preset_") if p != null else "own"
			if kits.is_empty() or kits.has(name):
				_cell(trial, ch, p, name, runs, first)
	for key: String in by_foe:
		print("FOE\t%s\t%d\t%d" % [key, by_foe[key][0], by_foe[key][1]])
	NodeTrial.leave(f)
	sheet.queue_free()
	finish(0)


func user_map() -> String:
	var path := "user://start_check_map.json"
	MapPreset.save(NodeTrial.map_of(f, {"kind": "battle", "id": "raider"}), path)
	return path


func _cell(chapter: ChapterDef, ch: CharacterDef, p: LoadoutDef, name: String, runs: int, first: int) -> void:
	var laid := _lay(chapter, ch, p)
	if laid.is_empty():
		print("RAW\t%s\t%s\t0\t放不下" % [ch.id, name])
		return
	var got := [0, 0, 0, 0, 0]
	for i in range(first, first + runs):
		var res := _one(chapter, laid, 1000 + i * 7919, foes[i - first])
		got[0] += int(res[0] and res[1] and res[2])
		for k in 4:
			got[k + 1] += int(res[k])
	print("RAW\t%s\t%s\t%d\t%s\t%s" % [ch.id, name, runs, "\t".join(got.map(func(n: int) -> String: return str(n))), laid["note"]])


## 出征页上摆好的那一盘：随机摆几种，都开一局试打，留最好的那种
func _lay(chapter: ChapterDef, ch: CharacterDef, p: LoadoutDef) -> Dictionary:
	sheet.choose_character(sheet._characters.find(ch))
	# 另造一块一样的盘来试：页上那块连着画面，每动一下都要重画
	var board := GridInventory.new(f.character_board_size(ch), RunState.BOARD_ID, true)
	board.select_faith(&"")
	ch.shape_board(board, f.items, f.meta.allocate_uid, false)
	if sheet.loans_on(ch):
		P07ExpeditionBags.lay(board, ch, f.items, f.meta.allocate_uid, P07ExpeditionBags.next_trip(f.meta, ch), [])
	var shown: GridInventory = sheet.board
	sheet.board = board
	var ids: Array[StringName] = []
	if p != null:
		ids = p.items.duplicate()
	elif not board.items().any(func(it: ItemInstance) -> bool: return it.def.tags.has(&"weapon")):
		ids.assign(f.loadout_of(&"standard").items.filter(func(id: StringName) -> bool: return not f.items.get_def(id).is_bag))
	ids.sort_custom(func(a: StringName, b: StringName) -> bool: return f.items.get_def(a).cell_count() > f.items.get_def(b).cell_count())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([ch.id, p.id if p != null else &""])
	var mine: Array[StringName] = ch.starting_bags.duplicate() if not sheet.loans_on(ch) else [] as Array[StringName]
	var best := {}
	for more in range(mine.size(), mine.size() + BAGS + 1):
		var bags: Array[StringName] = []
		for n in more:
			bags.append(mine[n] if n < mine.size() else &"bag_leather")
		var seen := 0
		for attempt in 400:
			var added := _scatter(board, bags + ids, rng)
			if added.size() == bags.size() + ids.size():
				var one := {"rows": sheet._star_layout({}), "ch": sheet._departure_character(), "note": "包%d" % board.bags().size()}
				one["worth"] = _worth(chapter, one)
				if best.is_empty() or one["worth"] > best["worth"]:
					best = one
				seen += 1
			added.reverse()     # 先拿东西再拿包
			for uid in added:
				board.remove(uid)
			if seen >= TRIES:
				break
		if seen > 0:
			break
	sheet.board = shown
	return best


## 一件件随机找能放的地方；放不下就停。展示柜里的不参战，不往里放
func _scatter(board: GridInventory, ids: Array[StringName], rng: RandomNumberGenerator) -> Array[int]:
	var out: Array[int] = []
	for id in ids:
		var it := ItemInstance.create(f.items.get_def(id), 0)
		it.uid = f.meta.allocate_uid()
		var spots := []
		for rot in 2:
			for y in board.size.y:
				for x in board.size.x:
					if board.can_place_item(it, Vector2i(x, y), rot) and (it.def.is_bag or not _in_case(board, it, Vector2i(x, y), rot)):
						spots.append([Vector2i(x, y), rot])
		if spots.is_empty():
			break
		var at: Array = spots[rng.randi_range(0, spots.size() - 1)]
		board.place(it, at[0], at[1])
		out.append(it.uid)
	return out


func _in_case(board: GridInventory, it: ItemInstance, at: Vector2i, rot: int) -> bool:
	return it.def.cells_rotated(rot).any(func(c: Vector2i) -> bool:
		var bag := board.get_item(board.bag_at(at + c))
		return bag != null and bag.def.bag_exhibit)


## 这种摆法打两种对手：打掉他几成 − 自己掉几成
func _worth(chapter: ChapterDef, laid: Dictionary) -> float:
	var trip := _begin(chapter, laid, 77)
	if trip == null:
		return -INF
	_cards(trip)
	var me := trip.compile_player(true)
	var sum := 0.0
	for i in 4:
		var foe := _foe(["raider", "flame_wolf", "butcher", "smuggler"][i])
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var r := BattleSim.run(me, foe, rng)
		sum += r.final.sides[0].resources.hp[0] / float(me.max_hp_int()) - r.final.sides[1].resources.hp[0] / float(foe.max_hp_int())
	return sum


func _foe(id: String) -> CombatantSpec:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var def := f.enemies.enemy(StringName(id))
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	return EnemyKit.spec_of(EnemyPlacer.build_content(def, pool, f.items, def.strength, rng)["content"], f.enemies, pool, f.items)


## 在三个点的小图上开局：对手另外从真图里抄来（[method _copy_foes]），不用每局造一张大图
func _begin(chapter: ChapterDef, laid: Dictionary, p_seed: int) -> RunState:
	NodeTrial.leave(f)
	RunSave.remove(f.save_path)
	var trip := f.begin(chapter, null, p_seed, [] as Array[int], laid["ch"], (laid["rows"] as Array).duplicate(true))
	if trip == null:
		push_error("开不了局")
	elif trip.travel.current_id < 0:
		f.pick_spawn(trip.map.entry_ids[p_seed % trip.map.entry_ids.size()])
	return trip


## 这个种子的魔法废墟里，离出生点最近的三场普通和最近的一场精英：[内容 × 4]。抄过的记在文件里，几个进程分着用
func _copy_foes(chapter: ChapterDef, p_seed: int) -> Array:
	var path := "%s/%d.json" % [COPY_DIR, p_seed]
	if FileAccess.file_exists(path):
		return MapGraph.normalize(JSON.parse_string(FileAccess.get_file_as_string(path)))
	var who := f.character_of(&"andreus")
	var trip := _begin(chapter, {"ch": who, "rows": []}, p_seed)
	var far := trip.map.spread({trip.travel.current_id: 0}, [trip.travel.current_id] as Array[int])
	var out := []
	for need: Array in [[&"battle", 3], [&"elite", 1]]:
		var here: Array = trip.map.nodes.values().filter(func(n: MapNode) -> bool: return n.type == need[0] and n.content.has("enemy"))
		here.sort_custom(func(a: MapNode, b: MapNode) -> bool: return [int(far.get(a.id, 999)), a.id] < [int(far.get(b.id, 999)), b.id])
		for n: MapNode in here.slice(0, need[1]):
			out.append(n.content)
	DirAccess.make_dir_recursive_absolute(COPY_DIR)
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(out))
	return _copy_foes(chapter, p_seed)


## 一局：[第一场赢, 第二场赢, 第三场赢, 精英赢]
func _one(chapter: ChapterDef, laid: Dictionary, p_seed: int, them: Array) -> Array:
	var trip := _begin(chapter, laid, p_seed)
	if trip == null:
		return [false, false, false, false]
	var out := []
	_cards(trip)
	var node := trip.map.get_node(NodeTrial.TARGET)
	for i in them.size():
		var type := &"battle" if i < 3 else &"elite"
		if i != 2:
			_ambush(trip)
		var won := trip.events.fight_content(node, type, (them[i] as Dictionary).duplicate(true), null, 0)
		out.append(won)
		var key := "%s\t%d\t%s" % [them[i]["enemy"], int(them[i].get("strength", 0)), type]
		var sum: Array = by_foe.get_or_add(key, [0, 0])
		sum[0] += 1
		sum[1] += int(won)
		_cards(trip)
	return out


## 欠着的牌都拿第一张
func _cards(trip: RunState) -> void:
	var lv := LevelModule.of(trip)
	var guard := 0
	while lv != null and lv.pending() > 0 and guard < 20 and not lv.offer().is_empty():
		lv.pick(0)
		guard += 1


## 安德烈乌斯的偷袭只有三次：头两场普通、精英各用一次
func _ambush(trip: RunState) -> void:
	if trip.skills != null and trip.skills.skill(&"ambush") != null and trip.skills.can_use(&"ambush") == "":
		trip.skills.use(&"ambush")
