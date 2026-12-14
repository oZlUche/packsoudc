## P04（docs/collaboration/P04.md §1、Q7、Q113）：永久词条。
##
## 词条存在实例上（[member ItemInstance.state] 的 [constant KEY]），跟着实物进出仓库（仓库 ↔ 局内两次换编号都整份复制 state）。
## 没有词条不写键，旧档逐字节不变。规则表在 `data/authoring/balance/affix_rules.json`（[constant PATH]），作者改数不改代码。
##
## 一条词条只改这件的一项主属性（伤害 / 格挡 / 护甲），候选四种：固定增量 `flat`、比例增量 `pct`、贴边 `edge`、留白 `room`。
## 贴边、留白是条件词条，条件不满足时休眠（不改数），在编译时判断；这里只管生成与合法性。
##
## 生成先过滤再抽：每种候选最多一次，空池就停，宁可少给也不填无效条。抽不满的槽如实记在 `miss` 里。
## 随机只用 [method seed_of] 派生的种子：局种、来源、节点、已提交次数、物品序号，不用全局编号、时钟或界面操作
class_name ItemAffixes
extends RefCounted

const PATH := "res://data/authoring/balance/affix_rules.json"
## 实例 state 里的键
const KEY := "affixes"
## 规则版本：存在每份词条上；读到不认识的版本整份丢弃（物品本体照留）
const RULES_VERSION := 1

const FLAT := &"flat"
const PCT := &"pct"
const EDGE := &"edge"
const ROOM := &"room"

const NUMERIC := &"numeric"
const SPACE := &"space"

## 主属性 → 战斗属性键
const STATS := {&"damage": &"damage", &"block": &"block", &"max_armor": &"max_armor"}

## 红装：独立，不入池
const RED := 5

static var _cached: Dictionary = {}


#region 规则表
## 读规则表（缓存）。读不到就返回空表：一条词条也不生成
static func rules() -> Dictionary:
	if _cached.is_empty():
		_cached = load_rules(PATH)
	return _cached


## 测试注入非法配置用
static func set_rules_for_test(r: Dictionary) -> void:
	_cached = r


static func load_rules(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## P04（Q-P04-1 答复）：构筑小样新局的普通搜索额外放行的包，同档、各取基础权重 1（[method SearchSession.candidates]）
static func search_bags(r: Dictionary = rules()) -> Array[StringName]:
	var out: Array[StringName] = []
	var raw: Variant = r.get("search_bags", [])
	if raw is Array:
		for id in raw:
			out.append(StringName(String(id)))
	return out


## 这件用哪项主属性；不在清单里返回空
## 旧赐福派生（`<id>_<faith>`）按本体查：已有词条的实物后来被赐福，原值照用，不静默丢（Q-P04-1 答复 3）；能不能新抽仍由 [method exclusion] 拦
static func stat_of(def: ItemDef, r: Dictionary = rules()) -> StringName:
	if def == null:
		return &""
	var id := def.blessed_of if def.is_blessed() else def.id
	return StringName(String((r.get("items", {}) as Dictionary).get(String(id), "")))


## 这个稀有度的总槽数区间 [下, 上]
static func slot_range(rarity: int, r: Dictionary = rules()) -> Vector2i:
	var rows: Array = r.get("slots_by_rarity", [])
	if rarity < 0 or rarity >= rows.size() or not (rows[rarity] is Array) or (rows[rarity] as Array).size() < 2:
		return Vector2i.ZERO
	var row: Array = rows[rarity]
	return Vector2i(maxi(0, int(row[0])), maxi(0, int(row[1])))


## 这个稀有度最多几条复杂（空间）词条
static func complex_cap(rarity: int, r: Dictionary = rules()) -> int:
	var caps: Array = r.get("complex_cap_by_rarity", [])
	return maxi(0, int(caps[rarity])) if rarity >= 0 and rarity < caps.size() else 0
#endregion


#region 合法性（Q113）
## 这件为什么不能有词条；能有返回空串。理由是给作者看的诊断，不进玩家界面
static func exclusion(def: ItemDef, r: Dictionary = rules()) -> String:
	if def == null:
		return "没有定义"
	if r.is_empty():
		return "没有词条规则表"
	var stat := stat_of(def, r)
	if stat == &"":
		return "不在词条清单里"
	if not STATS.has(stat):
		return "主属性 %s 不认识" % stat
	if def.is_bag:
		return "是包"
	if def.rarity >= RED:
		return "红装独立，不入池"
	if def.is_unique() or def.is_blessed() or def.has_faith() or def.is_sealed() or def.is_keepsake() or def.is_signature() or def.is_lesser():
		return "独有、赐福版、信仰物、封存或特殊道具"
	if def.combat == null or not def.combat.base_stats.has(String(stat)):
		return "主属性 %s 不在它的基础属性里（不会被消费）" % stat
	return ""


## 这件的全部合法候选 id（按规则表里的顺序），以及被排除的候选和理由。
## 返回 {"ok": [id...], "excluded": {id: 理由}}
static func candidates(def: ItemDef, db: ItemDatabase = null, r: Dictionary = rules()) -> Dictionary:
	var ok: Array[StringName] = []
	var excluded := {}
	var why := exclusion(def, r)
	var table: Dictionary = r.get("candidates", {})
	var stat := stat_of(def, r)
	for raw_id in table:
		var id := StringName(String(raw_id))
		if not why.is_empty():
			excluded[id] = why
			continue
		var row: Dictionary = table[raw_id] if table[raw_id] is Dictionary else {}
		var bad := _candidate_problem(id, row, def, stat, db)
		if bad.is_empty():
			ok.append(id)
		else:
			excluded[id] = bad
	return {"ok": ok, "excluded": excluded}


static func _candidate_problem(id: StringName, row: Dictionary, def: ItemDef, stat: StringName, db: ItemDatabase) -> String:
	var cat := StringName(String(row.get("category", "")))
	if cat != NUMERIC and cat != SPACE:
		return "类别 %s 不认识" % cat
	if id != FLAT and id != PCT and id != EDGE and id != ROOM:
		return "候选 %s 不认识" % id
	if id == PCT:
		if int(row.get("percent", 0)) <= 0:
			return "比例增量不是正数"
		if STATS[stat] == BattleStats.BLOCK or BattleStats.additive_only(STATS[stat]):
			return "%s 只许整数加减（305），不能按比例" % stat
		return ""
	var values: Dictionary = row.get("values", {})
	if int(values.get(String(stat), 0)) <= 0:
		return "没有 %s 的数值" % stat
	if id == ROOM and db != null and not room_possible(def, db, int(row.get("min_free", 2))):
		return "没有哪个包能整件装下它还空出 %d 格" % int(row.get("min_free", 2))
	return ""


## 留白有没有可能成立：有某个可取得的包，整件装得下（任一朝向）且还剩 [param min_free] 格
static func room_possible(def: ItemDef, db: ItemDatabase, min_free: int) -> bool:
	if def == null or def.shape == null or db == null:
		return false
	var need := def.shape.cell_count() + min_free
	for id in db.all_ids():
		var bag := db.get_def(id)
		if bag == null or not bag.is_bag or bag.shape == null or bag.is_unique() or bag.is_sealed():
			continue
		if not bag.bag_accept_tags.is_empty() and not def.has_any_tag(bag.bag_accept_tags):
			continue     # 只收别的东西的包（箭囊、药水带）装不进它
		if bag.shape.cell_count() < need:
			continue
		var room := bag.shape.size_rotated(0)
		for rot in 4:
			var sz := def.shape.size_rotated(rot)
			if sz.x <= room.x and sz.y <= room.y:
				return true
	return false


## 一份已存的词条合不合法（读档、导入时用）。返回问题清单；空 = 合法
static func problems(def: ItemDef, data: Dictionary, db: ItemDatabase = null, r: Dictionary = rules()) -> Array[String]:
	var out: Array[String] = []
	if int(data.get("v", -1)) != RULES_VERSION:
		out.append("规则版本 %s 不认识" % str(data.get("v", "无")))
		return out
	var cands: Dictionary = candidates(def, db, r)
	var ok: Array = cands["ok"]
	var rolls: Array = data.get("rolls", [])
	var seen := {}
	var complex := 0
	var table: Dictionary = r.get("candidates", {})
	var span := slot_range(def.rarity if def != null else -1, r)
	if rolls.size() > span.y:
		out.append("%d 条超过 %d 槽上限" % [rolls.size(), span.y])
	for raw in rolls:
		if not (raw is Dictionary):
			out.append("词条不是表")
			continue
		var id := StringName(String((raw as Dictionary).get("id", "")))
		if seen.has(id):
			out.append("重复 %s" % id)
		seen[id] = true
		if not ok.has(id):
			out.append("%s 不合法：%s" % [id, (cands["excluded"] as Dictionary).get(id, "不是候选")])
			continue
		var row: Dictionary = table.get(String(id), {})
		if bool(row.get("complex", false)):
			complex += 1
		for other in row.get("excludes", []):
			if seen.has(StringName(String(other))):
				out.append("%s 与 %s 互斥" % [id, other])
		if int((raw as Dictionary).get("value", 0)) != value_of(id, def, r):
			out.append("%s 的值 %s 与规则 %d 不符" % [id, str((raw as Dictionary).get("value")), value_of(id, def, r)])
	if complex > complex_cap(def.rarity if def != null else -1, r):
		out.append("复杂词条 %d 条超过上限 %d" % [complex, complex_cap(def.rarity if def != null else -1, r)])
	return out


## 这种候选给这件加多少：flat / edge / room 是点数，pct 是百分比
static func value_of(id: StringName, def: ItemDef, r: Dictionary = rules()) -> int:
	var row: Dictionary = (r.get("candidates", {}) as Dictionary).get(String(id), {})
	if id == PCT:
		return int(row.get("percent", 0))
	return int((row.get("values", {}) as Dictionary).get(String(stat_of(def, r)), 0))
#endregion


#region 生成
## 派生种子：同一局、同一来源、同一节点、同一次提交、同一件序号 → 同一组词条
static func seed_of(run_seed: int, source: String, node_id: int, commit_index: int, item_index: int) -> int:
	return hash("affix:%d:%s:%d:%d:%d" % [run_seed, source, node_id, commit_index, item_index])


## 抽一份词条。不能有词条、或抽到 0 槽，返回空表（不写键）。
## 返回 {"v", "src", "slots", "rolls": [{"id", "value"}...], "miss"?, "why"?}
static func roll(def: ItemDef, seed_value: int, source: String, db: ItemDatabase = null, r: Dictionary = rules()) -> Dictionary:
	if not exclusion(def, r).is_empty():
		return {}
	var span := slot_range(def.rarity, r)
	if span.y <= 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var slots := rng.randi_range(span.x, span.y)
	if slots <= 0:
		return {}
	var table: Dictionary = r.get("candidates", {})
	var weights: Dictionary = r.get("category_weights", {})
	var pool: Array = (candidates(def, db, r)["ok"] as Array).duplicate()
	var cap := complex_cap(def.rarity, r)
	var complex := 0
	var rolls: Array = []
	while rolls.size() < slots:
		# 先按类别权重抽类别（只在还有候选的类别里），再在类内等权
		var by_cat := {}
		for id in pool:
			var cand: Dictionary = table.get(String(id), {})
			if bool(cand.get("complex", false)) and complex >= cap:
				continue
			var cat := String(cand.get("category", ""))
			if not by_cat.has(cat):
				by_cat[cat] = []
			(by_cat[cat] as Array).append(id)
		var cats: Array = by_cat.keys()
		cats.sort()
		var total := 0.0
		for cat in cats:
			total += maxf(0.0, float(weights.get(cat, 0)))
		if cats.is_empty() or total <= 0.0:
			break
		var pick := rng.randf() * total
		var chosen := String(cats[cats.size() - 1])
		for cat in cats:
			pick -= maxf(0.0, float(weights.get(cat, 0)))
			if pick < 0.0:
				chosen = String(cat)
				break
		var in_cat: Array = by_cat[chosen]
		var id := StringName(String(in_cat[rng.randi_range(0, in_cat.size() - 1)]))
		rolls.append({"id": String(id), "value": value_of(id, def, r)})
		pool.erase(id)
		var row: Dictionary = table.get(String(id), {})
		if bool(row.get("complex", false)):
			complex += 1
		for other in row.get("excludes", []):
			pool.erase(StringName(String(other)))
	var out := {"v": RULES_VERSION, "src": source, "slots": slots, "rolls": rolls}
	if rolls.size() < slots:
		out["miss"] = slots - rolls.size()
	return out


## 给一件新实物生成一次并写上（已经有词条的不重掷）。返回写上的那份；没写返回空表
static func stamp(inst: ItemInstance, seed_value: int, source: String, db: ItemDatabase = null) -> Dictionary:
	if inst == null or inst.state.has(KEY):
		return {}
	var got := roll(inst.def, seed_value, source, db)
	if not got.is_empty():
		inst.state[KEY] = got
	return got
#endregion


#region 实例
static func of(inst: ItemInstance) -> Dictionary:
	if inst == null or not (inst.state.get(KEY) is Dictionary):
		return {}
	return inst.state[KEY]


## 读档后清理：只拿掉读不懂的（不是表、规则版本不认识、条目缺 id 或值），物品本体照留。
## 已抽的值照存照用：作者以后改规则表的数，不追改、不删玩家已有的词条（不合清单的条目编译时只休眠）。
## 返回拿掉时的理由；没动返回空
static func sanitize(inst: ItemInstance) -> String:
	if inst == null or not inst.state.has(KEY):
		return ""
	var why := malformed(inst.state[KEY])
	if not why.is_empty():
		inst.state.erase(KEY)
	return why


static func malformed(data: Variant) -> String:
	if not (data is Dictionary):
		return "词条不是表"
	var d: Dictionary = data
	if int(d.get("v", -1)) != RULES_VERSION:
		return "规则版本 %s 不认识" % str(d.get("v", "无"))
	if not (d.get("rolls", null) is Array):
		return "缺词条列表"
	for raw in d["rolls"]:
		if not (raw is Dictionary) or String((raw as Dictionary).get("id", "")).is_empty() or not ((raw as Dictionary).get("value", null) is float or (raw as Dictionary).get("value", null) is int):
			return "条目缺 id 或值"
	return ""
#endregion
