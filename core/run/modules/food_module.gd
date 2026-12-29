## 458（作者 2026-12-05，单位选 A 地图步数）：食物【吃】一次、持续 N 步。
##
## - 能吃的是 [member ItemDef.eat_steps] > 0 的道具（口粮、腌肉干、熏鱼、行军军粮……），还有水果（作者 12-06「让水果可以生吃」：
##   食堂表里归「水果」的食材，生吃给它下锅那一行的每秒回血，持续 [constant FRUIT_STEPS] 步；作者 12-12 起换成【回春】/【再生】层数，和那顿饭相加）。
## - 酒水这类另有 [member ItemDef.eat_axes]：每份每场开战带几层标准轴。吃下去这件就从棋盘上拿走，
##   它 [member ItemDef.combat] 的基础属性变成一份「饱食」，走 N 步后没了：每花一个行动点 −1，休息花两点就减二，免费的一步不减（MOD-656）。
## - N = eat_steps ± [constant SPREAD]（随机，至少 1）；同一种吃几次就叠几份，各自倒数，不封顶。
## - 吃的时候这件在对口的包里（药草囊），数值 × 包的 [member ItemDef.bag_amount_mult]（药草囊 = 量更多）。
## - 自然【食物翻倍】（[FoodDoublePerk]）把饱食的数值翻倍（急速除外）；按食物件数算的自然效果改数「生效中的饱食」（[method count]）。
## - 带在包里的食物不再给战斗属性（[method RunState.compile_player] 让编译器跳过 [constant TAG]）；敌人带着的照旧。
## 进度跟这一局的存档走（`modules.food`）。取它用 [method of]
class_name FoodModule
extends RunModule

const ID := &"food"
const TAG := &"food"
## 时长随机的幅度（±几步）
const SPREAD := 1
## 吃翻倍、药草囊的轴（原来是食物的属性，作者 12-12 改成层数）
const SCALED_AXES: Array[StringName] = [StatAxes.REGEN_STAMINA, StatAxes.REGEN_HP]
## 水果生吃持续几步（±SPREAD）
const FRUIT_STEPS := 3

## 吃了 / 到期了
signal food_changed()

## 每条 `{"id": 道具 id, "left": 还剩几步, "steps": 吃下时给的步数, "mult": 吃下时的数值倍率, "fruit": 生吃的水果}`
var entries: Array[Dictionary] = []
## 一局吃过几次（随机种子用，读档接着数）
var eaten_total: int = 0
## 花掉了、还没从各份上扣的行动点。走一步等到走完（[signal RunState.stepped]）再扣，进点那一下还算吃着
var _due: int = 0
var _wired: RunState = null


static func of(run: RunState) -> FoodModule:
	return run.module(ID) as FoodModule if run != null else null


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if _wired != run:
		_wired = run
		if not run.stepped.is_connected(_on_stepped):
			run.stepped.connect(_on_stepped)
		if run.travel != null:
			run.travel.clock.advanced.connect(func(_total: int, delta: int) -> void: _due += delta)
			run.travel.waited.connect(func(_actions: int) -> void: _settle())     # 原地耗时当场扣
		if run.events != null and not run.events.rested.is_connected(_on_rested):
			run.events.rested.connect(_on_rested)
	if run.hooks != null:
		run.hooks.register(&"free_search", _free_search)


## 这件能不能吃（棋盘上、带饱食时长、有战斗属性）
static func can_eat(run: RunState, inst: ItemInstance) -> bool:
	if of(run) == null or inst == null or inst.is_staked() or inst.is_reserved() or not is_edible(inst.def) or run.board == null:
		return false
	if ShopSession.blocks(run, inst.uid):     # QA-Shop-Eat：没付钱的不能吃
		return false
	return run.board.get_item(inst.uid) != null


## 这种道具吃不吃得了（看定义）
static func is_edible(def: ItemDef) -> bool:
	if def == null:
		return false
	if is_fruit(def):
		return true
	return def.eat_steps > 0 and ((def.combat != null and not def.combat.base_stats.is_empty()) or not def.eat_axes.is_empty())


## 食堂表里归「水果」的食材（生吃给回血）
static func is_fruit(def: ItemDef) -> bool:
	if def == null or not Canteen.is_ingredient(def):
		return false
	return String(Canteen.table_entry(def, Canteen.load_rules()).get("category", "")) == "fruit"


## 这种吃下去持续几步（随机前的基数）
static func steps_of(def: ItemDef) -> int:
	if def == null:
		return 0
	return FRUIT_STEPS if is_fruit(def) else def.eat_steps


## 吃下 [param inst]：拿走这件、挂一份饱食。返回 `{"steps": 几步, "stats": {属性: 量}}`；吃不了 = 空
func eat(inst: ItemInstance) -> Dictionary:
	if not can_eat(_run, inst):
		return {}
	var def := inst.def
	var mult := 1.0
	var bag := BattleCompiler.bag_fx_of(_run.board, inst.uid)
	if bag != null:
		mult = bag.bag_amount_mult
	eaten_total += 1
	var steps := roll_steps(def, hash("%d:food:%d" % [_run.run_seed, eaten_total]))
	var entry := {"id": String(def.id), "left": steps, "steps": steps, "mult": mult, "fruit": is_fruit(def)}
	var kits := KitModule.of(_run)     # KIT-01：紧挨着隔热餐套 → 正向步效多几步（拿走之前看邻格）
	if kits != null:
		var extra := kits.sleeve_extra(self, inst, entry)
		if extra > 0:
			steps += extra
			entry["left"] = steps
			entry["steps"] = steps
			entry["sleeve"] = extra
	_run.board.remove(inst.uid)
	GardenerSeeds.save_from(_run, def)     # GARDENER-02【留种】：生吃一件完整作物
	_drop_dish()
	entries.append(entry)
	Feats.on_ate(_run, def)     # ACH-02
	var back := RoleRun.of(_run).ate(_run)     # 478
	food_changed.emit()
	_run.refresh_encumbrance()
	_look()
	return {"steps": steps, "stats": stats_of(entry), "back": back}


## BAG-PACK-02、JOINT-02：当场端来的一份（没进过背包）：直接挂饱食
func serve(def: ItemDef) -> Dictionary:
	if not is_edible(def):
		return {}
	eaten_total += 1
	var steps := roll_steps(def, hash("%d:food:%d" % [_run.run_seed, eaten_total]))
	var entry := {"id": String(def.id), "left": steps, "steps": steps, "mult": 1.0, "fruit": is_fruit(def)}
	if DishRoad.is_dish(def):
		_drop_dish()
	entries.append(entry)
	Feats.on_ate(_run, def)     # ACH-02
	RoleRun.of(_run).ate(_run)     # 478
	food_changed.emit()
	_run.refresh_encumbrance()
	_look()
	return {"steps": steps, "stats": stats_of(entry)}


#region DISH-01 地方菜
## 正在生效的那道地方菜（没有 = 空）
func dish() -> Dictionary:
	for e in entries:
		if DishRoad.is_dish(def_of(e)):
			return e
	return {}


## 吃下别的：原来那道地方菜整份换掉，没用完的也没了
func _drop_dish() -> void:
	var old := dish()
	if not old.is_empty():
		entries.erase(old)


## [param key] 这一样还剩几次 / 几步
func road_left(key: StringName) -> int:
	var e := dish()
	if paused or e.is_empty():
		return 0
	return maxi(0, DishRoad.uses(def_of(e), key) - int((e.get("spent", {}) as Dictionary).get(String(key), 0)))


## 用掉 [param n] 次 / 步，用到没有为止
func use_road(key: StringName, n: int = 1) -> void:
	var take := mini(n, road_left(key))
	if take <= 0:
		return
	var e := dish()
	var spent: Dictionary = e.get("spent", {})
	spent[String(key)] = int(spent.get(String(key), 0)) + take
	e["spent"] = spent
	food_changed.emit()


## 并进这一局的规则：负重、能看见的距离、第一次休息
func modify(ctx: RunContext) -> void:
	var e := dish()
	if paused or e.is_empty():
		return
	var def := def_of(e)
	ctx.carry_capacity_mult += DishRoad.amount(def, DishRoad.CARRY)
	ctx.scout_range += DishRoad.amount(def, DishRoad.SCOUT)
	if road_left(DishRoad.REST) > 0:
		ctx.rest_bonus += DishRoad.amount(def, DishRoad.REST)


## 看得远了：站着的这个点当场再看一圈
func _look() -> void:
	if DishRoad.amount(def_of(dish()), DishRoad.SCOUT) > 0:
		_run.look_around()
#endregion


## 第 [param i] 份饱食多管几步（JOINT-03 灯下施食）
func extend(i: int, steps: int) -> void:
	entries[i]["left"] = int(entries[i]["left"]) + steps
	entries[i]["steps"] = int(entries[i]["steps"]) + steps
	food_changed.emit()


## 这次吃给几步：eat_steps ± SPREAD，至少 1
static func roll_steps(def: ItemDef, seed_: int) -> int:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return maxi(1, steps_of(def) + r.randi_range(-SPREAD, SPREAD))


## 一份饱食给的属性 {属性: 量}（翻倍、包的倍率都算进去）
func stats_of(entry: Dictionary) -> Dictionary:
	var def := def_of(entry)
	var out := {}
	if def == null or def.combat == null or bool(entry.get("fruit", false)):
		return out
	var mult := float(entry.get("mult", 1.0))
	var double := _double_factor()
	for key in def.combat.base_stats:
		var stat := StringName(String(key))
		var v := float(def.combat.base_stats[key]) * mult
		if stat != BattleStats.HASTE:
			v *= double
		out[stat] = v
	return out


func def_of(entry: Dictionary) -> ItemDef:
	if _run == null or _run.items == null:
		return null
	return _run.items.get_def(StringName(String(entry.get("id", ""))))


## 一份生吃水果的每秒回血 [固定, 百分数]（下锅那一行 × 包的倍率 × 翻倍）；不是水果 = 0
func fruit_regen_of(entry: Dictionary) -> Vector2:
	if not bool(entry.get("fruit", false)):
		return Vector2.ZERO
	var e := Canteen.entry_of(def_of(entry))
	if e.is_empty() or StringName(e["stat"]) != BattleStats.REGEN_HP:
		return Vector2.ZERO
	var k := float(entry.get("mult", 1.0)) * _double_factor()
	return Vector2(float(e.get("flat", 0.0)) * k, float(e.get("pct", 0.0)) * k)


## 生效中的水果合计每秒回血 [固定, 百分数]（[method RunState.compile_player] 加到那顿饭的回血上）
func regen_hp() -> Vector2:
	if paused:
		return Vector2.ZERO
	var out := Vector2.ZERO
	for e in entries:
		out += fruit_regen_of(e)
	return out


## 一份带的轴层数 {轴: 层}（酒水等不随翻倍、药草囊变）。
## 作者 12-12 把食物的耐力 / 生命回复改成了轴层数：这两条照旧吃翻倍和药草囊（和原来的属性一样，四舍五入、至少 1 层）
func axes_of(entry: Dictionary) -> Dictionary:
	var def := def_of(entry)
	if def == null or bool(entry.get("fruit", false)):
		return {}
	var k := float(entry.get("mult", 1.0)) * _double_factor()
	if is_equal_approx(k, 1.0):
		return def.eat_axes
	var out := {}
	for a in def.eat_axes:
		var n := int(def.eat_axes[a])
		if SCALED_AXES.has(StringName(String(a))):
			n = OrganTraits.layers(n * k)
		out[a] = n
	return out


## 一份给的东西，一样一句：属性、轴层数、水果的回血、地方菜走图时的用处（吃下时的短提示用）
func gives_of(entry: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var stats := stats_of(entry)
	for s in stats:
		out.append(Glossary.mod_text(StatModifier.make(s, StatModifier.Mode.ADD, float(stats[s]))))
	var axes := axes_of(entry)
	for a in axes:
		out.append(EffectSays.axis(StringName(String(a)), int(axes[a])))
	var regen := fruit_regen_of(entry)
	if roundi(regen.x) > 0:
		out.append(EffectSays.axis(StatAxes.REGEN_HP, roundi(regen.x)))
	if roundi(regen.y) > 0:
		out.append(EffectSays.axis(StatAxes.REGEN_HP_PCT, roundi(regen.y)))
	out.append_array(DishRoad.lines(def_of(entry), entry.get("spent", {})))
	return out


## 自然【食物翻倍】在不在（不在 = 1）
func _double_factor() -> float:
	var altar := AltarModule.of(_run)
	var perk := altar.perk(&"food_double") if altar != null else null
	return float(perk.get("factor")) if perk != null else 1.0


## 一种水果生吃给几层 [回春, 再生]（下锅那一行四舍五入，至少 1）；不是水果 = 0
static func fruit_stacks(def: ItemDef) -> Vector2i:
	if not is_fruit(def):
		return Vector2i.ZERO
	var e := Canteen.entry_of(def)
	if e.is_empty():
		return Vector2i.ZERO
	return Vector2i(maxi(1, roundi(float(e["flat"]))) if e.has("flat") else 0, maxi(1, roundi(float(e["pct"]))) if e.has("pct") else 0)


## 生效中的饱食有几份
func count() -> int:
	return entries.size()


## 生效中的饱食各是哪件道具（一份一条，同一种吃两次就两条）
func active_defs() -> Array[ItemDef]:
	var out: Array[ItemDef] = []
	for e in entries:
		var d := def_of(e)
		if d != null:
			out.append(d)
	return out


## 按道具并起来的行（buff 栏、地图状态牌用）：`{"id", "def", "count": 几份, "left": 最短还剩几步, "mods": 合计的属性}`，按 id 排
func rows() -> Array[Dictionary]:
	var by: Dictionary = {}
	for e in entries:
		var d := def_of(e)
		if d == null:
			continue
		var key := String(d.id)
		if not by.has(key):
			by[key] = {"id": key, "def": d, "count": 0, "left": int(e["left"]), "sum": {}, "axes": {}, "regen": Vector2.ZERO, "road": DishRoad.lines(d, e.get("spent", {}))}
		var row: Dictionary = by[key]
		row["count"] = int(row["count"]) + 1
		row["left"] = mini(int(row["left"]), int(e["left"]))
		var stats := stats_of(e)
		for s in stats:
			row["sum"][s] = float(row["sum"].get(s, 0.0)) + float(stats[s])
		var ax := axes_of(e)
		for a in ax:
			row["axes"][a] = int(row["axes"].get(a, 0)) + int(ax[a])
		row["regen"] = (row["regen"] as Vector2) + fruit_regen_of(e)
	var keys := by.keys()
	keys.sort()
	var out: Array[Dictionary] = []
	for k in keys:
		var row: Dictionary = by[k]
		var mods: Array = []
		for s in row["sum"]:
			mods.append(StatModifier.make(s, StatModifier.Mode.ADD, float(row["sum"][s])))
		row["mods"] = mods
		row.erase("sum")
		var lines: Array[String] = []
		for a in row["axes"]:
			lines.append(EffectSays.gain(CombatEffect.Target.SELF, EffectSays.axis(StringName(String(a)), int(row["axes"][a]))))
		var rg: Vector2 = row["regen"]     # 作者 12-12：水果写成【回春】/【再生】层数
		if roundi(rg.x) > 0:
			lines.append(EffectSays.gain(CombatEffect.Target.SELF, EffectSays.axis(StatAxes.REGEN_HP, roundi(rg.x))))
		if roundi(rg.y) > 0:
			lines.append(EffectSays.gain(CombatEffect.Target.SELF, EffectSays.axis(StatAxes.REGEN_HP_PCT, roundi(rg.y))))
		lines.append_array(row["road"])
		row.erase("road")
		row["lines"] = lines
		out.append(row)
	return out


## 开战编译：每份饱食的属性加到角色基线上
func compile_into(input: CompileInput) -> void:
	if paused:
		return
	for e in entries:
		var stats := stats_of(e)
		for stat in stats:
			input.baseline_mods.append(StatModifier.make(stat, StatModifier.Mode.ADD, float(stats[stat])))
		var ax := axes_of(e)
		for a in ax:
			input.shift_axis(StringName(String(a)), int(ax[a]))


## 花掉 [param n] 个行动点：每份少 n 步，到 0 就没了
func tick(n: int = 1) -> void:
	if paused:
		return
	if n <= 0 or entries.is_empty():
		return
	var had_dish := not dish().is_empty()
	var i := entries.size() - 1
	while i >= 0:
		var left := int(entries[i]["left"]) - n
		if left <= 0:
			entries.remove_at(i)
		else:
			entries[i]["left"] = left
		i -= 1
	food_changed.emit()
	if had_dish and dish().is_empty():
		_run.refresh_encumbrance()     # 崖风翅的负重跟着没了


func _on_stepped(_node_id: int, _reason: StringName) -> void:
	_settle()


func _settle() -> void:
	var n := _due
	_due = 0     # 暂停期间花的不补扣
	tick(n)


func _on_rested(_node: MapNode, _got: int) -> void:
	use_road(DishRoad.REST)


## DISH-01 发条糖：这次搜索免不免时间；[param commit] = 真的用掉
func _free_search(commit: bool) -> bool:
	var ok := road_left(DishRoad.SEARCH) > 0
	if ok and commit:
		use_road(DishRoad.SEARCH)
	return ok


func to_dict() -> Dictionary:
	if entries.is_empty() and eaten_total == 0:
		return {}
	return {"entries": entries.duplicate(true), "eaten": eaten_total}


func restore(d: Dictionary) -> void:
	entries.clear()
	for e in d.get("entries", []):
		if e is Dictionary:
			var ed := e as Dictionary
			entries.append({"id": String(ed.get("id", "")), "left": int(ed.get("left", 1)), "steps": int(ed.get("steps", 1)), "mult": float(ed.get("mult", 1.0)), "fruit": bool(ed.get("fruit", false))})
			if int(ed.get("sleeve", 0)) > 0:
				entries[-1]["sleeve"] = int(ed["sleeve"])     # JOINT-03：读档后也认得隔热餐套多给过
			if ed.get("spent") is Dictionary:
				var spent := {}
				for k in ed["spent"]:
					spent[String(k)] = int(ed["spent"][k])
				entries[-1]["spent"] = spent
	eaten_total = int(d.get("eaten", 0))
