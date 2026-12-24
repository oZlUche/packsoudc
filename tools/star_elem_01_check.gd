## STAR-ELEM-01：占星师之外的角色带着星轨仪（借来的经尺），按五种流派、四个阶段各配一身东西，能凑出几条星轨。
## 三种认法一起量：名单（改之前）、新规则、新规则去掉护甲。「有心摆」= 把身上的东西拿起来重摆，经尺上摆得出这条线；
## 「随手摆」（不算章节补给）= 照流派木桩的贪心摆法，正好成线。只出表，不改数
##     godot --headless --path . --script res://tools/star_elem_01_check.gd -- [每格种子数] [list]
## 带 list 时先列每件道具算哪一种
extends CliTool

const Items := preload("res://core/inventory/star_items.gd")
const Matcher := preload("res://core/inventory/star_match.gd")
const Grid := preload("res://core/run/star_grid.gd")
const Core := preload("res://core/run/star_core_state.gd")
const RULER := &"bag_star_ruler"
## 章节补给：谁出发都有
const SUPPLY: Array[String] = ["knife", "bandage"]
const MODES: Array[String] = ["名单", "新规则", "新规则去护甲"]

var db := ItemDatabase.new()
var core := Core.new()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := int(args[0]) if args.size() > 0 else 30
	db.load_dir()
	if args.has("list"):
		_list()
	core.borrow(1)
	var pool := ContentPaths.load_asset("enemy_pools", "standard_ruins") as EnemyPool
	var brackets := BalanceMatrix.brackets_of("ascension_3")
	var total := {}
	var shift := 0     # 每个角色换一批种子，不然配出来的东西都一样
	for file in DirAccess.get_files_at("res://data/characters"):
		var who := load("res://data/characters/" + file.trim_suffix(".remap")) as CharacterDef
		if who == null or who.id == &"astrologer":
			continue
		var ch := who.duplicate() as CharacterDef
		var bags: Array[StringName] = [RULER]
		shift += 1000
		bags.append_array(who.starting_bags)
		ch.starting_bags = bags
		for a in ArchetypeBuilder.ARCHETYPES:
			for k in brackets.size():
				for s in seeds:
					var d := ArchetypeBuilder.one(a, k, shift + s, pool, db, ch, k >= 2)
					for m in MODES.size():
						for key: String in ["全部", "流派 " + String(a), "阶段 %d" % k]:
							_count(total, key, m, d)
	print("| 分组 | 认法 | 局数 | 有心摆：至少一条 | 地地 | 地水地 | 随手摆：至少一条 |\n|---|---|---|---|---|---|---|")
	for key: String in total:
		for m in MODES.size():
			var c: Dictionary = total[key][m]
			var n := float(c["n"])
			print("| %s | %s | %d | %.1f%% | %.1f%% | %.1f%% | %.1f%% |" % [key, MODES[m], c["n"], 100 * c["any"] / n, 100 * c["AA"] / n, 100 * c["ABA"] / n, 100 * c["loose"] / n])
	finish(0)


func _count(total: Dictionary, key: String, mode: int, d: Dictionary) -> void:
	if not total.has(key):
		total[key] = range(MODES.size()).map(func(_m: int) -> Dictionary: return {"n": 0, "any": 0, "AA": 0, "ABA": 0, "loose": 0})
	var c: Dictionary = total[key][mode]
	var got := _lines(d, mode)
	c["n"] += 1
	for id: String in got:
		c[id] += int(got[id])


## 同一身东西算过一次就记着
var _memo := {}


func _lines(d: Dictionary, mode: int) -> Dictionary:
	var key := [hash(d["layout"]), mode]
	if _memo.has(key):
		return _memo[key]
	var defs: Array[ItemDef] = []
	for id: String in d["picked"] + SUPPLY:
		defs.append(db.get_def(StringName(id)))
	var aa := _can(defs, "AA", mode)
	var aba := _can(defs, "ABA", mode)
	var board := CalibrationRecorder.board_of(d, db)
	var loose := false
	for bag in board.bags():
		if bag.def.id == RULER:
			var listed := {}
			for it in board.items():
				listed[it.def.id] = _letter(it.def, mode)
			var hit: Dictionary = Matcher.resolve(Grid.read(board, bag.uid, "ruler", listed, {}), core.recipes)[0]
			loose = not hit.is_empty()
	var out := {"AA": aa, "ABA": aba, "any": aa or aba, "loose": loose}
	_memo[key] = out
	return out


func _letter(def: ItemDef, mode: int) -> String:
	if mode == 0:
		return String(Items.LISTED.get(def.id, ""))
	if mode == 2 and def.has_tag(&"armor") and not def.has_tag(&"shield") and not Items.LISTED.has(def.id):
		return ""
	return Items.letter_of(def)


## 在一块空经尺上，从左到右挨着摆得出这个次序吗
func _can(defs: Array[ItemDef], pattern: String, mode: int) -> bool:
	var ruler := db.get_def(RULER)
	var g := GridInventory.new(Vector2i(4, 2), RunState.BOARD_ID, true)
	g.place(ItemInstance.create(ruler, 0), Vector2i.ZERO, 0)
	return _put(g, defs, pattern, mode, 0, {})


func _put(g: GridInventory, defs: Array[ItemDef], pattern: String, mode: int, from: int, used: Dictionary) -> bool:
	if pattern == "":
		return true
	for i in defs.size():
		if used.has(i) or _letter(defs[i], mode) != pattern[0]:
			continue
		for x in range(from, 4):
			for rot in 4:
				var it := ItemInstance.create(defs[i], 0)
				for y in 2:
					if not g.can_place_item(it, Vector2i(x, y), rot) or not g.place(it, Vector2i(x, y), rot):
						continue
					var last := -1
					for lx in 4:
						if g.cell_uid(Vector2i(lx, 0)) == it.uid:
							last = lx
					used[i] = true
					var ok := last >= 0 and _put(g, defs, pattern.substr(1), mode, last + 1, used)
					used.erase(i)
					g.remove(it.uid)
					if ok:
						return true
	return false


func _list() -> void:
	var by := {}
	for id in db.ids(true):
		var def := db.get_def(id)
		var letter := Items.letter_of(def)
		var two := (def.has_tag(&"weapon") or def.has_tag(&"trinket")) and Items.born_with(def).size() > 1
		if letter != "" or two:
			var row := "两种都带，不算" if letter == "" else letter
			by.get_or_add(row, []).append(def.display_name)
	for k: String in by:
		print("%s（%d）：%s" % [k, by[k].size(), "、".join(by[k])])
