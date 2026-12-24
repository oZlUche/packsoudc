## 466 契约难度：玩家在九条选项里各自分级加点，总点数决定奖励档；开局前把选择合成一份 [DifficultyDef]（id `pact`），
## 下游照旧读这一份。选择 = `{选项 id(String): 级数}`，0 级不写（[method clean] 统一成这种形状）。
##
## 全部 0 级 = 原来的 `normal`（守卫兵器架、钟塔通风口、秘法灯只认这个 id）。
## 奖励档按 [member PactRules.thresholds]（旧 A0～A12 的点数）走台阶，过了最后一个门槛每 [member PactRules.tail_step] 点再升一档；
## 计分系数按点数在 [member ScoreRules.difficulty_mults] 上插值，最后一个门槛以后每点 +[member PactRules.score_tail]。
class_name Pact
extends RefCounted

const ID := &"pact"
## 开铜板的局外解锁（原来解锁进阶一的那枚成就发它）
const UNLOCK := &"pact_open"
## 奖励档掉落表、旧档对照之外，按档查表的地方最多查到这一档
const MAX_TABLE_TIER := 12

## 这些字段不由选项决定：名字说明、解锁、奖励档和掉落（[method compose] 自己填）
const OWN_FIELDS := ["id", "display_name", "display_names", "description", "descriptions", "challenge", "challenges", "level",
	"requires_unlock", "grants_unlock", "search_floors", "held_floor_percent", "elite_rarity", "pact", "points"]
## 整数里取更严的那个而不是相加：休息点留几成（越小越严）、敌情可视距离（越小越严，0 = 不限）
const MIN_FIELDS := ["rest_keep_percent", "intel_range"]
## 整数里后写的直接盖掉（参数，不是加成）
const SET_FIELDS := ["advanced_skip_first", "hunter_chase_window"]

static var _options: Array[PactOptionDef] = []


## 全部选项，按 order 排好
static func options() -> Array[PactOptionDef]:
	if _options.is_empty():
		var list: Array[PactOptionDef] = []
		list.assign(ContentPaths.load_typed(ContentPaths.PACT_OPTIONS, PactOptionDef))
		list.sort_custom(func(a: PactOptionDef, b: PactOptionDef) -> bool: return a.order < b.order or (a.order == b.order and String(a.id) < String(b.id)))
		_options = list
	return _options


static func option(id: Variant) -> PactOptionDef:
	for o in options():
		if String(o.id) == String(id):
			return o
	return null


static func max_rank(id: Variant) -> int:
	var o := option(id)
	return o.max_rank() if o != null else 0


static func rules() -> PactRules:
	return PactRules.load_rules()


## 整理一份选择：键统一成 String、丢掉不认识的选项、级数夹到 0～最高、0 级去掉
static func clean(sel: Variant) -> Dictionary:
	var out := {}
	if not (sel is Dictionary):
		return out
	for key in (sel as Dictionary):
		var o := option(key)
		var v: Variant = sel[key]
		if o == null or not (v is int or v is float):
			continue
		var r := clampi(int(v), 0, o.max_rank())
		if r > 0:
			out[String(o.id)] = r
	return out


## 总点数
static func points(sel: Variant) -> int:
	var n := 0
	var c := clean(sel)
	for key in c:
		n += option(key).points_at(int(c[key]))
	return n


## 奖励档：门槛表里到了哪一档；过了最后一个门槛每 tail_step 点再升一档（没有上限）
static func tier(p_points: int) -> int:
	var r := rules()
	if r == null or r.thresholds.is_empty():
		return 0
	var t := 0
	for i in r.thresholds.size():
		if p_points >= r.thresholds[i]:
			t = i
	var last: int = r.thresholds[r.thresholds.size() - 1]
	if p_points > last and r.tail_step > 0:
		t += floori(float(p_points - last) / float(r.tail_step))
	return t


## 第 [param t] 档的门槛点数（档数超过表时按 tail_step 往后推）
static func threshold(t: int) -> int:
	var r := rules()
	if r == null or r.thresholds.is_empty() or t <= 0:
		return 0
	var n := r.thresholds.size()
	if t < n:
		return r.thresholds[t]
	return r.thresholds[n - 1] + (t - n + 1) * maxi(1, r.tail_step)


## 计分系数：门槛之间按点数线性插值，最后一个门槛以后每点 + score_tail。四舍五入到千分位
static func score_mult(p_points: int) -> float:
	var r := rules()
	var mults := ScoreRules.load_rules().difficulty_mults
	if r == null or r.thresholds.is_empty() or mults.is_empty():
		return 1.0
	var p := maxi(0, p_points)
	var n := mini(r.thresholds.size(), mults.size())
	var last: int = r.thresholds[n - 1]
	if p >= last:
		return snappedf(mults[n - 1] + r.score_tail * float(p - last), 0.001)
	for i in range(n - 1):
		var a: int = r.thresholds[i]
		var b: int = r.thresholds[i + 1]
		if p >= a and p < b:
			return snappedf(lerpf(mults[i], mults[i + 1], float(p - a) / float(b - a)), 0.001)
	return mults[0]


## 旧进阶 N（0～12，超出夹到边）对应的选择
static func legacy(level: int) -> Dictionary:
	var r := rules()
	if r == null or r.legacy.is_empty():
		return {}
	return clean(r.legacy[clampi(level, 0, r.legacy.size() - 1)])


## 一份选择相当于旧进阶几（不完全等于任何一档 = -1）
static func legacy_of(sel: Variant) -> int:
	var c := clean(sel)
	var r := rules()
	if r == null:
		return -1
	for i in r.legacy.size():
		if clean(r.legacy[i]) == c:
			return i
	return -1


## 到第 [param rank] 级为止的累计效果，一句话（当前语言）；0 级给空
static func describe(id: Variant, rank: int, lang: String = "") -> String:
	var o := option(id)
	if o == null or rank <= 0:
		return ""
	rank = mini(rank, o.max_rank())
	if o.total_field != &"" and o.total_text != "":
		var total := 0
		for i in rank:
			var f := o.ranks[i].fields
			if f != null and String(o.total_field) in f:
				total += int(f.get(o.total_field))
		return Names.pick(o.total_texts, o.total_text, lang).replace("{total}", str(total))
	return rank_text(o.ranks[rank - 1], lang)


## 一级自己的那句（当前语言）；`{字段名}` 换成这一级 [member PactRank.fields] 里的数
static func rank_text(rk: PactRank, lang: String = "") -> String:
	if rk == null:
		return ""
	var s := Names.pick(rk.texts, rk.text, lang)
	if rk.fields == null:
		return s
	for m in TextTemplate.cached_regex("\\{([a-z_]+)\\}").search_all(s):
		var key := m.get_string(1)
		if key in rk.fields:
			s = s.replace("{%s}" % key, str(rk.fields.get(key)))
	return s


## 陈列、战利品记的难度：契约难度带上点数（`pact:14`），别的就是 id
static func record_id(difficulty_id: StringName, p_points: int) -> String:
	return "%s:%d" % [ID, p_points] if difficulty_id == ID else String(difficulty_id)


## 拼成这一局的难度。全 0 = 原来的 normal 定义
static func compose(sel: Variant) -> DifficultyDef:
	var c := clean(sel)
	if c.is_empty():
		return ContentPaths.load_asset("difficulties", "normal") as DifficultyDef
	var d := DifficultyDef.new()
	var base := DifficultyDef.new()
	var pts := points(c)
	d.id = ID
	d.pact = c.duplicate()
	d.points = pts
	d.level = tier(pts)
	d.requires_unlock = UNLOCK     # 铜板没开不能拿契约开局（[method GameFlow.begin] 查）
	d.display_name = "难度 %d 点" % pts
	d.display_names = {"en": "Difficulty %d" % pts}
	for o in options():
		for i in int(c.get(String(o.id), 0)):
			var f := o.ranks[i].fields
			if f != null:
				_merge(d, f, base)
	var r := rules()
	if r != null and not r.tiers.is_empty():
		var row: Dictionary = r.tiers[clampi(d.level, 0, r.tiers.size() - 1)]
		d.search_floors = (row.get("search_floors", {}) as Dictionary).duplicate(true)
		d.held_floor_percent = int(row.get("held_floor_percent", -1))
		d.elite_rarity = int(row.get("elite_rarity", -1))
	return d


static func _merge(d: DifficultyDef, f: DifficultyDef, base: DifficultyDef) -> void:
	for p in f.get_property_list():
		if not (int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE) or not (int(p["usage"]) & PROPERTY_USAGE_STORAGE):
			continue
		var key := String(p["name"])
		if OWN_FIELDS.has(key):
			continue
		var v: Variant = f.get(key)
		var dv: Variant = base.get(key)
		if key == "mechanics":
			for m in f.mechanics:
				_merge_mechanic(d, m)
			continue
		if key == "effects":
			for e in f.effects:
				d.effects.append(e.duplicate(true))
			continue
		if typeof(v) == typeof(dv) and v == dv:
			continue
		match typeof(v):
			TYPE_INT:
				var cur: int = d.get(key)
				if MIN_FIELDS.has(key):
					d.set(key, v if cur == dv else mini(cur, v))
				elif SET_FIELDS.has(key):
					d.set(key, v)
				else:
					d.set(key, cur + int(v) - int(dv))
			TYPE_FLOAT:
				d.set(key, float(d.get(key)) + float(v) - float(dv))
			TYPE_BOOL:
				d.set(key, bool(d.get(key)) or bool(v))
			TYPE_DICTIONARY:
				var merged: Dictionary = (d.get(key) as Dictionary).duplicate(true)
				merged.merge((v as Dictionary).duplicate(true), true)
				d.set(key, merged)
			_:
				d.set(key, v)


## 同一种机制只留一份：侵蚀把后面几级的效果并进第一级那份；别的种类后来的盖掉
static func _merge_mechanic(d: DifficultyDef, m: RunMechanic) -> void:
	if m == null:
		return
	for i in d.mechanics.size():
		var cur := d.mechanics[i]
		if cur.get_script() != m.get_script():
			continue
		if cur is ErosionMechanic:
			for e in (m as ErosionMechanic).effects:
				(cur as ErosionMechanic).effects.append(e.duplicate(true))
		else:
			d.mechanics[i] = m.duplicate(true)
		return
	d.mechanics.append(m.duplicate(true))
