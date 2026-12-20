## MOD-647 真局驱动：开一局自由模式，用实物把食物在普通格、非对口包、对口包之间挪，再用宿主原来的
## [method FoodModule.eat] 吃下；每一步把吃下时记的倍率、剩步、战前明细（[BattlePassives] 的饱食条）和编译差
## （同一刻编译两次：带饱食 / 让饱食模块暂停）拿出来，和 [Mod647Calc] 从定义与格子独立推出来的比。
##
## - 倍率：吃下那一刻自己找包、自己判对口；和宿主记进饱食的那份比。吃下以后再挪包、挪别的件，已记的倍率不该变。
## - 翻倍：自然【食物翻倍】现有信仰数据里没有，这里人工造一份（复制自然之神的定义，只留这一条效果）；宿主每次现读，
##   所以取得前吃下的也跟着翻 —— 记成观察，独立计算照「现在有没有」算。
## - 剩步：每份吃下时的步数自己按同一条种子式推；走图时每收到一次「走完一步」各减 1，和宿主比；行动点另记。
## - 止于编译：开场生命池、战斗里的回复不核。
## 来源分两列：自然 = 开局套装带的口粮、真走图扣的步；人工 = 这里放进去的包、食物和造出来的翻倍。
class_name Mod647Run
extends RefCounted

const CHAPTER := "res://data/chapters/free_mode.tres"
const KIT := &"standard"
const FAITH := &"nature"
const NATURAL := "自然"
const MANUAL := "人工"

var flow: GameFlow = null
var run: RunState = null
var food: FoodModule = null
var cfg: Mod647Config = null
## 自己记的翻倍状态（不读宿主）
var factor := 1.0
## 自己记的生效中的饱食，和宿主 entries 同序：{"def", "mult", "left", "uid"}
var parts: Array[Dictionary] = []
## 每个阶段一行
var rows: Array[Dictionary] = []
var notes: Array[String] = []
var _eaten := 0
var _ticks := 0
var _faiths_saved: Dictionary = {}


static func open(p_flow: GameFlow, sd: int, raw: Variant = null) -> Mod647Run:
	var r := Mod647Run.new()
	r.flow = p_flow
	r.cfg = Mod647Config.from(raw)
	var ch := (load(CHAPTER) as ChapterDef).duplicate() as ChapterDef
	ch.coaches = {}
	p_flow.chapters = [ch] as Array[ChapterDef]
	var kit: LoadoutDef = null
	for l in p_flow.loadouts:
		if l.id == KIT:
			kit = l
	r.run = p_flow.begin(ch, kit, sd, [] as Array[int], null, [], null, &"", 0, -1, 0, 0, &"", null, &"")
	if r.run == null:
		return r
	if r.run.phase == RunState.Phase.PICK_SPAWN:
		r.run.pick_spawn(r.run.map.entry_ids[0])
	r.run.set_module_enabled(&"hunters", false)
	r.food = FoodModule.of(r.run)
	r._eaten = r.food.eaten_total if r.food != null else 0
	r.run.stepped.connect(r._on_stepped)
	r._faiths_saved = r.run.faith_defs
	r.notes.append("布置：种子 %d、套装 %s、不奉神、猎手关" % [sd, String(KIT)])
	return r


func close() -> void:
	if run != null and run.stepped.is_connected(_on_stepped):
		run.stepped.disconnect(_on_stepped)


func board() -> GridInventory:
	return run.board


#region 摆放（人工）
## 放一个包到棋盘空处；返回编号，放不下 0
func put_bag(id: StringName) -> int:
	var def := run.items.get_def(id)
	if def == null:
		return 0
	var inst := ItemInstance.create(def, 0)
	for y in board().size.y:
		for x in board().size.x:
			for rot in [0, 1]:
				if board().can_place_item(inst, Vector2i(x, y), rot) and board().place(inst, Vector2i(x, y), rot):
					return inst.uid
	return 0


## [param bag_uid] 里能整件放下 [param def] 的一处 [格, 转向]；没有空数组
func spot_in(bag_uid: int, def: ItemDef, ignore_uid: int = GridInventory.EMPTY_UID) -> Array:
	var bag := board().get_item(bag_uid)
	if bag == null or def == null:
		return []
	var mine := {}
	for c in bag.def.cells_rotated(bag.rotation):
		mine[bag.origin + c] = true
	for at in mine:
		for rot in [0, 1, 2, 3]:
			if not board().can_place_def(def, at, rot, ignore_uid):
				continue
			var inside := true
			for c in def.cells_rotated(rot):
				if not mine.has((at as Vector2i) + c):
					inside = false
			if inside:
				return [at, rot]
	return []


## 新放一件到 [param bag_uid] 里；返回编号，放不下 0
func put_food(id: StringName, bag_uid: int) -> int:
	var def := run.items.get_def(id)
	var s := spot_in(bag_uid, def)
	if s.is_empty():
		return 0
	var inst := ItemInstance.create(def, 0)
	return inst.uid if board().place(inst, s[0], int(s[1])) else 0


## 用宿主的挪动把 [param uid] 挪进 [param bag_uid]
func move_into(uid: int, bag_uid: int) -> bool:
	var inst := board().get_item(uid)
	if inst == null:
		return false
	var s := spot_in(bag_uid, inst.def, uid)
	return not s.is_empty() and InventoryService.move(board(), uid, board(), s[0], int(s[1]))


## 把包（连里面的）挪到棋盘别处
func move_bag(bag_uid: int) -> bool:
	var bag := board().get_item(bag_uid)
	if bag == null:
		return false
	var was: Vector2i = bag.origin
	for y in range(board().size.y - 1, -1, -1):
		for x in range(board().size.x - 1, -1, -1):
			var at := Vector2i(x, y)
			if at == was:
				continue
			if InventoryService.move(board(), bag_uid, board(), at, bag.rotation):
				return true
	return false


## 包放在棋盘哪（左上格）
func where_bag(bag_uid: int) -> String:
	var b := board().get_item(bag_uid)
	return str(b.origin) if b != null else "不在"


## 某件在哪：棋盘上「包名#编号」/「普通」，地上「地上」，都不在「没了」
func where(uid: int) -> String:
	if board().get_item(uid) != null:
		var b := Mod647Calc.bag_under(board(), uid)
		return "%s#%d" % [String(board().get_item(b).def.id), b] if b != 0 else "不在包里"
	if run.storage != null and run.storage.has_item(uid):
		return "地上"
	return "没了"
#endregion


#region 翻倍（人工造）
## 开 / 关人工造的【食物翻倍】：复制自然之神的定义，只留这一条效果，奉它；关 = 不奉神、定义换回
func set_double(on: bool) -> void:
	if on:
		var base := _faiths_saved.get(FAITH, null) as FaithDef
		var defs := _faiths_saved.duplicate()
		var dup := (base.duplicate() if base != null else FaithDef.new()) as FaithDef
		dup.id = FAITH
		var p := FoodDoublePerk.new()
		dup.perks = [p] as Array[FaithPerk]
		defs[FAITH] = dup
		run.faith_defs = defs
		run.choose_starting_faith(FAITH)
		factor = p.factor
	else:
		run.choose_starting_faith(&"")
		run.faith_defs = _faiths_saved
		factor = 1.0
#endregion


#region 吃与走
## 吃下 [param uid]（宿主原来的 eat），先独立记该给的倍率与步数，再和宿主比。[param src] = 自然 / 人工
func eat(uid: int, label: String, src: String) -> Dictionary:
	var inst := board().get_item(uid)
	var before_n := food.entries.size()
	var bag_uid := Mod647Calc.bag_under(board(), uid) if inst != null else 0
	var ate := {"uid": uid, "id": String(inst.def.id) if inst != null else "", "at": where(uid),
		"fx_host": "", "mult_expect": Mod647Calc.mult_now(board(), uid) if inst != null else 1.0}
	var fx := BattleCompiler.bag_fx_of(board(), uid)
	ate["fx_host"] = "%s ×%s" % [String(fx.id), _num(fx.bag_amount_mult)] if fx != null else "无"
	var steps_expect := FoodModule.roll_steps(inst.def, hash("%d:food:%d" % [run.run_seed, _eaten + 1])) if inst != null else 0
	var got := food.eat(inst) if inst != null else {}
	ate["got"] = not got.is_empty()
	if not got.is_empty():
		_eaten += 1
		var e: Dictionary = food.entries[food.entries.size() - 1]
		ate["mult_entry"] = float(e["mult"])
		ate["steps"] = int(e["steps"])
		ate["steps_expect"] = steps_expect
		ate["gone"] = board().get_item(uid) == null
		ate["added"] = food.entries.size() - before_n
		parts.append({"def": inst.def, "mult": float(ate["mult_expect"]), "left": steps_expect, "uid": uid})
	ate["bag"] = bag_uid
	return snap(label, src, ate)


## 真走图 [param n] 步（优先走回走过的点，少碰新内容）；返回 {"steps": 收到几次走完一步, "clock": 行动点花了几}
func walk(n: int) -> Dictionary:
	var t0 := _ticks
	var c0 := run.travel.clock.total
	for i in n:
		var moves := run.travel.available_moves()
		if moves.is_empty() or run.is_over():
			break
		var pick: int = moves[0]
		for m in moves:
			if run.map.get_node(m).is_visited():
				pick = m
				break
		if not flow.step_to(pick):
			break
		_settle()
	return {"steps": _ticks - t0, "clock": run.travel.clock.total - c0}


func _settle() -> void:
	var guard := 0
	while GameFlow.is_overlay(flow.screen) and guard < 30:
		guard += 1
		match flow.screen:
			GameFlow.Screen.PREBATTLE:
				flow.start_battle()
			GameFlow.Screen.LOOT:
				flow.take_all_loot()
			GameFlow.Screen.SEARCH:
				run.events.current_search.leave()
			GameFlow.Screen.SHOP:
				run.events.current_shop.leave()
			GameFlow.Screen.RANSOM:
				flow.refuse_ransom()
			GameFlow.Screen.EVENT:
				if run.events.pending_event() != null:
					flow.choose_event(0)
				else:
					flow.resume()
			_:
				flow.resume()


func _on_stepped(_node_id: int, _reason: StringName) -> void:
	_ticks += 1
	var i := parts.size() - 1
	while i >= 0:
		var left := int(parts[i]["left"]) - 1
		if left <= 0:
			parts.remove_at(i)
		else:
			parts[i]["left"] = left
		i -= 1
#endregion


#region 读与比
## 同一刻编译两次（带饱食 / 饱食模块暂停）的差：{"stats": {属性: 量}, "max_hp": 生命上限差, "axes": {轴: 层}, "pct": {属性: 乘算因子}}
func compile_diff() -> Dictionary:
	var with_food := run.compile_player(true)
	food.paused = true
	var without := run.compile_player(true)
	food.paused = false
	var st := {}
	var pct := {}
	var keys := {}
	for k in with_food.baseline.keys():
		keys[String(k)] = true
	for k in without.baseline.keys():
		keys[String(k)] = true
	for k in keys:
		var sk := StringName(k)
		var d := StatMath.to_float(with_food.baseline.total_of(sk)) - StatMath.to_float(without.baseline.total_of(sk))
		if absf(d) > 0.0001:
			st[k] = d
			pct[k] = float(with_food.baseline.percent_factor(sk)) / float(StatMath.ONE)
	var ax := {}
	for a in with_food.axes:
		var d := int(with_food.axes[a]) - int(without.axes.get(a, 0))
		if d != 0:
			ax[String(a)] = d
	for a in without.axes:
		if not with_food.axes.has(a):
			ax[String(a)] = -int(without.axes[a])
	return {"stats": st, "pct": pct, "axes": ax, "max_hp": StatMath.to_float(with_food.max_hp - without.max_hp),
		"notes": _food_notes(with_food)}


## 战前明细里的饱食条：[{id, stacks, mods {属性: 量}, note}]
static func _food_notes(spec: CombatantSpec) -> Array:
	var out: Array = []
	for n in spec.passives:
		var pn := n as PassiveNote
		if pn == null or not String(pn.id).begins_with("food:"):
			continue
		var mods := {}
		for m in pn.mods:
			mods[String(m.stat)] = float(mods.get(String(m.stat), 0.0)) + float(m.amount)
		out.append({"id": String(pn.id).trim_prefix("food:"), "stacks": pn.stacks, "mods": mods, "note": pn.note})
	return out


## 记一个阶段：宿主的饱食、自己的、明细、编译差、预期，逐项比
func snap(label: String, src: String, ate: Dictionary = {}) -> Dictionary:
	var row := {"label": label, "src": src, "ate": ate, "why": []}
	var off := cfg.why()
	if off != "":
		row["off"] = off
		rows.append(row)
		return row
	var host: Array = []
	for e in food.entries:
		host.append({"id": String(e["id"]), "left": int(e["left"]), "steps": int(e["steps"]), "mult": float(e["mult"])})
	row["host"] = host
	var mine: Array = []
	var pairs: Array = []
	for p in parts:
		mine.append({"id": String((p["def"] as ItemDef).id), "left": int(p["left"]), "mult": float(p["mult"])})
		pairs.append([p["def"], float(p["mult"])])
	row["mine"] = mine
	var want_all := Mod647Calc.total(pairs, factor)
	row["expect"] = want_all
	var diff := compile_diff()
	row["diff"] = diff
	row["factor"] = factor
	var why: Array = row["why"]
	# 吃下这一口
	if not ate.is_empty() and bool(ate.get("got", false)):
		if absf(float(ate["mult_entry"]) - float(ate["mult_expect"])) > 0.0001:
			why.append("倍率：宿主记 %s，自己推 %s" % [_num(float(ate["mult_entry"])), _num(float(ate["mult_expect"]))])
		if int(ate["steps"]) != int(ate["steps_expect"]):
			why.append("步数：宿主 %d，自己推 %d" % [int(ate["steps"]), int(ate["steps_expect"])])
		if not bool(ate["gone"]) or int(ate["added"]) != 1:
			why.append("吃下没拿走这件或没恰好加一份")
	# 每份
	if host.size() != mine.size():
		why.append("份数：宿主 %d，自己 %d" % [host.size(), mine.size()])
	else:
		for i in host.size():
			if host[i]["id"] != mine[i]["id"] or int(host[i]["left"]) != int(mine[i]["left"]) or absf(float(host[i]["mult"]) - float(mine[i]["mult"])) > 0.0001:
				why.append("第 %d 份：宿主 %s，自己 %s" % [i + 1, str(host[i]), str(mine[i])])
	# 编译差 = 预期 × 该属性的乘算因子
	var want := {}
	var st: Dictionary = want_all["stats"]
	for k in st:
		if String(k) == String(BattleStats.MAX_HP):
			continue
		want[k] = float(st[k]) * float((diff["pct"] as Dictionary).get(k, 1.0))
	var got_st := (diff["stats"] as Dictionary).duplicate()
	got_st.erase(String(BattleStats.MAX_HP))
	if not Mod647Calc.same(got_st, want):
		why.append("编译差：%s，预期 %s" % [Mod647Calc.fmt(got_st), Mod647Calc.fmt(want)])
	var hp_want := float(st.get(String(BattleStats.MAX_HP), 0.0))
	if absf(float(diff["max_hp"]) - hp_want) > 0.01:
		why.append("生命上限编译差 %s，预期 %s" % [_num(float(diff["max_hp"])), _num(hp_want)])
	if not Mod647Calc.same(diff["axes"], want_all["axes"], 0.0):
		why.append("轴层数差：%s，预期 %s" % [Mod647Calc.fmt(diff["axes"]), Mod647Calc.fmt(want_all["axes"])])
	# 明细：按道具合计
	var per := {}
	for p in parts:
		var id := String((p["def"] as ItemDef).id)
		if not per.has(id):
			per[id] = {"n": 0, "left": 999999, "pairs": []}
		per[id]["n"] = int(per[id]["n"]) + 1
		per[id]["left"] = mini(int(per[id]["left"]), int(p["left"]))
		(per[id]["pairs"] as Array).append([p["def"], float(p["mult"])])
	var notes_: Array = diff["notes"]
	if notes_.size() != per.size():
		why.append("明细条数：%d，预期 %d" % [notes_.size(), per.size()])
	for n in notes_:
		var id := String(n["id"])
		if not per.has(id):
			why.append("明细多出 %s" % id)
			continue
		var w: Dictionary = Mod647Calc.total(per[id]["pairs"], factor)["stats"]
		if int(n["stacks"]) != int(per[id]["n"]) or not Mod647Calc.same(n["mods"], w):
			why.append("明细 %s：%d 份 %s，预期 %d 份 %s" % [id, int(n["stacks"]), Mod647Calc.fmt(n["mods"]), int(per[id]["n"]), Mod647Calc.fmt(w)])
		elif String(n["note"]).find(str(int(per[id]["left"]))) < 0:
			why.append("明细 %s 的剩步没写 %d" % [id, int(per[id]["left"])])
	row["ok"] = why.is_empty()
	rows.append(row)
	return row


## 宿主状态的指纹（预览前后比）：饱食、吃过几次、棋盘上的件与位置、地上件数、行动点、走了几步
func fingerprint() -> String:
	var items_: Array = []
	for it in board().items():
		var i := it as ItemInstance
		items_.append("%d:%s@%s/%d" % [i.uid, String(i.def.id), str(i.origin), i.rotation])
	items_.sort()
	return "%s|%d|%s|%d|%d|%d" % [str(food.entries), food.eaten_total, ",".join(items_),
		run.storage.item_count() if run.storage != null else -1, run.travel.clock.total, _ticks]


static func _num(v: float) -> String:
	return ("%.2f" % v).trim_suffix("0").trim_suffix("0").trim_suffix(".")
#endregion
