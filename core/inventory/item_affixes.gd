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
##
## P05-1（docs/collaboration/P05.md §1）：来源白名单。规则表的 `sources` 给每种来源一行：
## - `scope`：`listed` = 只认 `items` 清单里点名的（P04 的掉落范围，照旧）；`category` = 按品类标签推主属性（`categories`，
##   铁匠成品、旧物用），见 [method main_stat]
## - `initial`：生成时给几条 —— `rarity` 按稀有度槽数（掉落），`one` = 有槽就给一条（全真料打造的一次免费初始抽取），`none` = 不给（尘制标准版、旧物）
## 候选可写 `sources`（只在这些来源出现）和 `exclusive`（来源独占：普通加工池不出）。规则表没有 `sources` 时一切照 P04（任何来源都按 listed + rarity）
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
## RACK-01：只能租一趟的背架。留白看有没有放得下的包时不算它们，不然长武器会抽到回营后就用不上的留白
const RENTED_BAGS: Array[StringName] = [&"rent_rack_long", &"rent_rack_wide", &"rent_rack_pouch"]

const NUMERIC := &"numeric"
const SPACE := &"space"
## AFFIX-01：联动（看旁边是什么）、代价（多给也多付）
const LINK := &"link"
const PRICE := &"price"

## 主属性 → 战斗属性键
const STATS := {&"damage": &"damage", &"block": &"block", &"max_armor": &"max_armor"}

## 红装：独立，不入池
const RED := 5

## P05-1：来源（规则表 `sources` 的键）。掉落类按 P04 的点名清单，加工类按品类
const SRC_SEARCH := "search"
const SRC_LOOT := "loot"
const SRC_HIGH_RISK := "high_risk"
const SRC_CORE := "core"
const SRC_EVENT := "event"
const SRC_DUST := "dust"
const SRC_REAL := "real"
const SRC_LEGACY := "legacy"
## 普通加工池（刷新、补空槽、转移）：不出来源独占的候选
const POOL_PROCESS := "process"
const SCOPE_LISTED := "listed"
const SCOPE_CATEGORY := "category"
const INITIAL_RARITY := "rarity"
const INITIAL_ONE := "one"
const INITIAL_NONE := "none"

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
## P05-2（Q48）品质开关：legacy = 铁匠铺照旧打出享倍率的旧品质；p05 = 打出新品质（只记打造结果，编译不加数）。
## 规则表不写 = legacy（P04 行为）。可逆：关回 legacy 只影响之后打的，已经打出的新品质照新规则解释
const QUALITY_LEGACY := "legacy"
const QUALITY_P05 := "p05"


static func quality_mode(r: Dictionary = rules()) -> String:
	return str(r.get("quality_mode", QUALITY_LEGACY))


## P05-2：新加工（刷新、补空槽、转移）对这件的兼容限制：旧品质保留原倍率，不和新加工叠加。能加工返回空串
static func compat_problem(inst: ItemInstance) -> String:
	if inst == null:
		return "没有这件"
	if inst.legacy_quality():
		return "旧品质保留原倍率，不能再做新加工（免得原倍率和新加工叠加）"
	return ""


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


## P05-1：这件的主属性，不限 P04 的点名清单：清单里有就用清单的，否则按规则表 `categories`（`[[标签, 主属性], ...]`，
## 按顺序第一条命中的标签）推。赐福派生按本体。推不出返回空。只说「这件的词条改哪项」，能不能有词条另由 [method exclusion_for] 判
static func main_stat(def: ItemDef, r: Dictionary = rules()) -> StringName:
	var listed := stat_of(def, r)
	if listed != &"" or def == null:
		return listed
	var cats: Variant = r.get("categories", [])
	if not (cats is Array):
		return &""
	for row in cats:     # 赐福派生的标签和本体一样，直接看它自己的
		if row is Array and (row as Array).size() == 2 and def.tags.has(StringName(String(row[0]))):
			return StringName(String(row[1]))
	return &""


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
	return _exclusion_with_stat(def, stat_of(def, r), "不在词条清单里")


## P05-1：按来源判这件能不能有词条（白名单外的来源、范围外的品类都给理由）；能有返回空串
static func exclusion_for(def: ItemDef, source: String, r: Dictionary = rules()) -> String:
	if def == null:
		return "没有定义"
	if r.is_empty():
		return "没有词条规则表"
	if not has_sources(r):
		return exclusion(def, r)
	var row := source_row(source, r)
	if row.is_empty():
		return "来源 %s 不在白名单里" % source
	if String(row.get("scope", SCOPE_LISTED)) == SCOPE_CATEGORY:
		if def.is_bag:     # 包和红装先给本来的理由，不说「推不出主属性」
			return "是包"
		if def.rarity >= RED:
			return "红装独立，不入池"
		return _exclusion_with_stat(def, main_stat(def, r), "品类推不出主属性")
	return _exclusion_with_stat(def, stat_of(def, r), "不在词条清单里")


static func _exclusion_with_stat(def: ItemDef, stat: StringName, missing: String) -> String:
	if stat == &"":
		return missing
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


## P05-1：按来源（或 [constant POOL_PROCESS] 普通加工池）列合法候选。返回 {"ok": [id...], "excluded": {id: 理由}, "empty": 空池原因（有候选时为空串）}
static func pool(def: ItemDef, source: String, db: ItemDatabase = null, r: Dictionary = rules()) -> Dictionary:
	var ok: Array[StringName] = []
	var excluded := {}
	var why := exclusion_for(def, SRC_REAL if source == POOL_PROCESS else source, r)
	var table: Dictionary = r.get("candidates", {})
	var stat := main_stat(def, r) if source == POOL_PROCESS or String(source_row(source, r).get("scope", SCOPE_LISTED)) == SCOPE_CATEGORY else stat_of(def, r)
	for raw_id in table:
		var id := StringName(String(raw_id))
		if not why.is_empty():
			excluded[id] = why
			continue
		var row: Dictionary = table[raw_id] if table[raw_id] is Dictionary else {}
		var bad := _source_problem(row, source)
		if bad.is_empty():
			bad = _candidate_problem(id, row, def, stat, db)
		if bad.is_empty():
			ok.append(id)
		else:
			excluded[id] = bad
	var empty := ""
	if ok.is_empty():
		empty = why if not why.is_empty() else ("没有候选" if excluded.is_empty() else "候选都被排除")
	return {"ok": ok, "excluded": excluded, "empty": empty}


## 候选的来源限制：写了 `sources` 只在这些来源出现；`exclusive` 的不进普通加工池
static func _source_problem(row: Dictionary, source: String) -> String:
	if (source == POOL_PROCESS or source == SRC_REAL or source == SRC_DUST) and bool(row.get("exclusive", false)):     # P05-3：制作的初始词条也走普通池
		return "来源独占，普通加工池不出"
	var only: Variant = row.get("sources", null)
	if only is Array and (source == POOL_PROCESS or not (only as Array).has(source)):
		return "只在 %s 出现" % ", ".join(only as Array)
	return ""


static func _candidate_problem(id: StringName, row: Dictionary, def: ItemDef, stat: StringName, db: ItemDatabase) -> String:
	var cat := StringName(String(row.get("category", "")))
	if not [NUMERIC, SPACE, LINK, PRICE].has(cat):
		return "类别 %s 不认识" % cat
	if AffixKinds.ALL.has(id):
		return AffixKinds.problem(id, row, def, stat)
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
		if bag == null or not bag.is_bag or bag.shape == null or bag.is_unique() or bag.is_sealed() or bag.bag_exhibit or RENTED_BAGS.has(id) or bag.has_tag(&"no_random_source") or OddBags.kind_of(bag) != "" or PackRules.kind_of(bag) == "rack":     # 展示柜里的不参战，留白在那儿成立不了；BAG-PACK-04 四种怪包和轮转架有自己的放法，不拿它们当「有包能成立」；不进随机来源的（只从一种敌人身上掉的空壳包）平时遇不到，也不算
			continue
		if not bag.bag_accept_tags.is_empty() and not def.has_any_tag(bag.bag_accept_tags):
			continue     # 只收别的东西的包（箭囊、药水带）装不进它
		if bag.shape.cell_count() < need:
			continue
		if _fits_whole(def.shape, bag.shape):
			return true
	return false


## 道具（任一朝向）能不能整件落在包的格子里。按真实格子比，不看外框：壳包外框够长，中间有缺口就放不下
static func _fits_whole(item: ItemShape, bag: ItemShape) -> bool:
	var has := {}
	for c in bag.cells_rotated(0):
		has[c] = true
	var room := bag.size_rotated(0)
	for rot in 4:
		var sz := item.size_rotated(rot)
		var cells := item.cells_rotated(rot)
		for y in range(room.y - sz.y + 1):
			for x in range(room.x - sz.x + 1):
				if cells.all(func(c: Vector2i) -> bool: return has.has(c + Vector2i(x, y))):
					return true
	return false


## 一份已存的词条合不合法（读档、导入时用）。返回问题清单；空 = 合法
static func problems(def: ItemDef, data: Dictionary, db: ItemDatabase = null, r: Dictionary = rules()) -> Array[String]:
	var out: Array[String] = []
	if int(data.get("v", -1)) != RULES_VERSION:
		out.append("规则版本 %s 不认识" % str(data.get("v", "无")))
		return out
	var src := String(data.get("src", ""))
	var stat := stat_for(def, src, r)
	var by_category := stat != stat_of(def, r) or (has_sources(r) and String(source_row(src, r).get("scope", SCOPE_LISTED)) == SCOPE_CATEGORY)
	var cands: Dictionary = pool(def, src, db, r) if by_category else candidates(def, db, r)     # P05-3：按品类的来源对照它自己的池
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
		if int((raw as Dictionary).get("value", 0)) != value_of(id, def, r, stat):
			out.append("%s 的值 %s 与规则 %d 不符" % [id, str((raw as Dictionary).get("value")), value_of(id, def, r, stat)])
	if complex > complex_cap(def.rarity if def != null else -1, r):
		out.append("复杂词条 %d 条超过上限 %d" % [complex, complex_cap(def.rarity if def != null else -1, r)])
	return out


## 这种候选给这件加多少：flat / edge / room 是点数，pct 是百分比
## P05-3：[param stat] 给了按它取值（按品类推主属性的来源用 [method stat_for]），不给按清单
static func value_of(id: StringName, def: ItemDef, r: Dictionary = rules(), stat: StringName = &"") -> int:
	var row: Dictionary = (r.get("candidates", {}) as Dictionary).get(String(id), {})
	if id == PCT:
		return int(row.get("percent", 0))
	if row.has("tiers"):
		return AffixKinds.tier_value(row, stat if stat != &"" else stat_of(def, r), def.rarity)
	return int((row.get("values", {}) as Dictionary).get(String(stat if stat != &"" else stat_of(def, r)), 0))


## P05-3：这个来源的词条落在哪个主属性上 —— 按品类推的来源（尘制、真料、旧物）和普通加工池用 [method main_stat]，其余照清单
static func stat_for(def: ItemDef, source: String, r: Dictionary = rules()) -> StringName:
	if source == POOL_PROCESS or (has_sources(r) and String(source_row(source, r).get("scope", SCOPE_LISTED)) == SCOPE_CATEGORY):
		return main_stat(def, r)
	return stat_of(def, r)
#endregion


#region 加工开关（P05-7 回退）
## 加工三项：单槽刷新、补空槽、词条转移
const PROCESS_KINDS: Array[String] = ["refresh", "fill", "transfer"]


## P05-7 回退：这一项加工现在开不开新的一次（规则表 `process_open`，{refresh, fill, transfer} → 真 / 假）。
## 表里没有这个键 = 全开（旧配置照旧）；写了但不是表（含空值）或某项不是真假 = 关。关了只是不再报价、不再提交新的一次：
## 读档、已有词条和锁位、已付的结果、刷新待选的结清都照旧
static func process_open(kind: String, r: Dictionary = rules()) -> bool:
	if not r.has("process_open"):
		return true
	var sw: Variant = r["process_open"]
	if not (sw is Dictionary):
		return false
	var v: Variant = (sw as Dictionary).get(kind, true)
	return v is bool and bool(v)


## 导入检查：`process_open` 可以不写；写了就得是表（空值也算写了），键只许三项加工，值只许真假。返回问题清单
static func process_open_problems(r: Dictionary = rules()) -> Array[String]:
	var out: Array[String] = []
	if not r.has("process_open"):
		return out
	var sw: Variant = r["process_open"]
	if not (sw is Dictionary):
		out.append("process_open：要 {refresh, fill, transfer} → 真 / 假（现在 %s）" % JSON.stringify(sw))
		return out
	for k in (sw as Dictionary):
		if not PROCESS_KINDS.has(String(k)):
			out.append("process_open.%s：不认识（只有 %s）" % [String(k), ", ".join(PROCESS_KINDS)])
		elif not ((sw as Dictionary)[k] is bool):
			out.append("process_open.%s：要真 / 假（现在 %s）" % [String(k), JSON.stringify((sw as Dictionary)[k])])
	return out
#endregion


#region 来源（P05-1）
## 规则表有没有来源白名单（没有 = 照 P04：任何来源按点名清单 + 稀有度槽数）
static func has_sources(r: Dictionary = rules()) -> bool:
	return r.get("sources", null) is Dictionary


## 一种来源的那一行；不在白名单里返回空表
static func source_row(source: String, r: Dictionary = rules()) -> Dictionary:
	var src: Variant = r.get("sources", {})
	if not (src is Dictionary):
		return {}
	var row: Variant = (src as Dictionary).get(source, null)
	return row if row is Dictionary else {}


## 这件从这个来源出生时给几条 [下, 上]：rarity = 稀有度槽数，one = 有槽就一条，none = 0。没有白名单时照 P04 用稀有度槽数
static func initial_span(def: ItemDef, source: String, r: Dictionary = rules()) -> Vector2i:
	var span := slot_range(def.rarity if def != null else -1, r)
	if not has_sources(r):
		return span
	match String(source_row(source, r).get("initial", INITIAL_RARITY)):
		INITIAL_NONE:
			return Vector2i.ZERO
		INITIAL_ONE:
			return Vector2i.ONE if span.y > 0 else Vector2i.ZERO
	return span


## 这件加工时最多几条（同档上限：稀有度槽数的上限）
static func process_cap(def: ItemDef, r: Dictionary = rules()) -> int:
	return slot_range(def.rarity if def != null else -1, r).y
#endregion


#region 生成
## 派生种子：同一局、同一来源、同一节点、同一次提交、同一件序号 → 同一组词条
static func seed_of(run_seed: int, source: String, node_id: int, commit_index: int, item_index: int) -> int:
	return hash("affix:%d:%s:%d:%d:%d" % [run_seed, source, node_id, commit_index, item_index])


## 抽一份词条。不能有词条、或抽到 0 槽，返回空表（不写键）。
## 返回 {"v", "src", "slots", "rolls": [{"id", "value"}...], "miss"?, "why"?}
static func roll(def: ItemDef, seed_value: int, source: String, db: ItemDatabase = null, r: Dictionary = rules()) -> Dictionary:
	if not exclusion_for(def, source, r).is_empty():
		return {}
	var span := initial_span(def, source, r)
	if span.y <= 0:
		return {}
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var slots := rng.randi_range(span.x, span.y)
	if slots <= 0:
		return {}
	var table: Dictionary = r.get("candidates", {})
	var weights: Dictionary = r.get("category_weights", {})
	var remaining: Array = ((pool(def, source, db, r) if has_sources(r) else candidates(def, db, r))["ok"] as Array).duplicate()
	var cap := complex_cap(def.rarity, r)
	var complex := 0
	var rolls: Array = []
	while rolls.size() < slots:
		# 先按类别权重抽类别（只在还有候选的类别里），再在类内按 [method weight_in] 抽
		var by_cat := {}
		for id in remaining:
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
		var id := pick_in(by_cat[chosen], rng, r)
		rolls.append({"id": String(id), "value": value_of(id, def, r, stat_for(def, source, r))})
		remaining.erase(id)
		var row: Dictionary = table.get(String(id), {})
		if bool(row.get("complex", false)):
			complex += 1
		for other in row.get("excludes", []):
			remaining.erase(StringName(String(other)))
	var out := {"v": RULES_VERSION, "src": source, "slots": slots, "rolls": rolls}
	if rolls.size() < slots:
		out["miss"] = slots - rolls.size()
	return out


## AFFIX-01：候选在它那一类里的权重（`weight`，不写 = 1）
static func weight_in(id: StringName, r: Dictionary = rules()) -> float:
	return maxf(0.0, float(((r.get("candidates", {}) as Dictionary).get(String(id), {}) as Dictionary).get("weight", 1)))


## 在一类里抽一条：权重都一样时等概率（随机数的走法和以前一样），不一样时按权重
static func pick_in(ids: Array, rng: RandomNumberGenerator, r: Dictionary = rules()) -> StringName:
	var weights: Array[float] = []
	for id in ids:
		weights.append(weight_in(StringName(String(id)), r))
	if weights.max() == weights.min():
		return StringName(String(ids[rng.randi_range(0, ids.size() - 1)]))
	return StringName(String(ids[MapRng.pick_index(weights, rng)]))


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
