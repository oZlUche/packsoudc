## COLLECTOR-02 / 08 收藏家【开幕献礼】与【展品图录】三级（docs/plans/2026-12-19-collector-catalog.md 01–24）。
##
## 展柜里的展品按材质计件（每件一种材质，多格算一件，同名分别计、一摞按件数），每条组合独立核对，同一件可供多条共用：
## 凑够最低数就亮，每条至多一份。扣掉最低数后，强化栏的材质每多一件强化一次，各材质各计到两次。
## 【开幕献礼】开放 01–06，【展品图录】每级按顺序再开六条（07–12、13–18、19–24）。开战前按柜内物品锁定（[method compile]），
## 战斗里由 `core/battle/exhibit_battle.gd` 全自动结算。
extends RefCounted

const Showcase_ := preload("res://core/inventory/showcase.gd")

const CARD_OPENING := &"card_collector_opening"
const CARD_CATALOG := &"card_collector_catalog"
## 每种材质超出最低数后最多计几次强化
const BOOST_CAP := 2
const MATERIALS: Array[StringName] = [&"metal", &"wood", &"stone", &"cloth", &"herb", &"gem", &"bone", &"leather", &"clay", &"flesh"]

## UNIQUE-02【空白铭牌】在 [method counts] 里单记一格：每条组合各拿它顶一件
const ANY := &"any"

## 组合：编号、战斗里认的键、最低需求、强化材质、要哪张牌（0 = 开幕献礼，1–3 = 图录第几级）、要不要柜外武器
const COMBOS := [
	{"no": "01", "key": "crossbow", "need": {&"metal": 2, &"wood": 2}, "boost": [&"metal", &"wood"], "tier": 0},
	{"no": "02", "key": "wall", "need": {&"metal": 2, &"stone": 1}, "boost": [&"stone"], "tier": 0},
	{"no": "03", "key": "incense", "need": {&"wood": 2, &"herb": 1}, "boost": [&"herb"], "tier": 0},
	{"no": "04", "key": "decoy", "need": {&"cloth": 2, &"leather": 1}, "boost": [&"leather"], "tier": 0},
	{"no": "05", "key": "cannon", "need": {&"metal": 1, &"gem": 2}, "boost": [&"gem"], "tier": 0},
	{"no": "06", "key": "feast", "need": {&"bone": 2, &"flesh": 1}, "boost": [&"bone"], "tier": 0},
	{"no": "07", "key": "urn", "need": {&"clay": 2, &"cloth": 1}, "boost": [&"clay"], "tier": 1},
	{"no": "08", "key": "echo", "need": {&"wood": 2, &"gem": 2}, "boost": [&"gem"], "tier": 1, "weapon": true},
	{"no": "09", "key": "ram", "need": {&"metal": 2, &"wood": 2, &"stone": 1}, "boost": [&"stone"], "tier": 1},
	{"no": "10", "key": "flask", "need": {&"herb": 2, &"leather": 1, &"flesh": 1}, "boost": [&"flesh"], "tier": 1},
	{"no": "11", "key": "grind", "need": {&"bone": 2, &"clay": 1, &"stone": 1}, "boost": [&"bone"], "tier": 1},
	{"no": "12", "key": "quickdraw", "need": {&"cloth": 1, &"leather": 2, &"wood": 1}, "boost": [&"cloth"], "tier": 1, "weapon": true},
	{"no": "13", "key": "clockwork", "need": {&"metal": 4, &"cloth": 2}, "boost": [&"metal"], "tier": 2, "weapon": true},
	{"no": "14", "key": "wicker", "need": {&"wood": 4, &"herb": 1, &"leather": 1}, "boost": [&"wood"], "tier": 2},
	{"no": "15", "key": "pavise", "need": {&"stone": 4, &"metal": 1}, "boost": [&"stone"], "tier": 2},
	{"no": "16", "key": "prism", "need": {&"gem": 4, &"metal": 2, &"wood": 2}, "boost": [&"gem"], "tier": 2},
	{"no": "17", "key": "salve", "need": {&"clay": 4, &"herb": 2, &"wood": 2}, "boost": [&"clay"], "tier": 2},
	{"no": "18", "key": "banner", "need": {&"bone": 1, &"leather": 2, &"flesh": 2}, "boost": [&"flesh"], "tier": 2, "weapon": true},
	{"no": "19", "key": "hush", "need": {&"cloth": 4, &"wood": 1, &"gem": 1}, "boost": [&"cloth"], "tier": 3},
	{"no": "20", "key": "rivet", "need": {&"leather": 4, &"metal": 1, &"stone": 1}, "boost": [&"leather"], "tier": 3},
	{"no": "21", "key": "antidote", "need": {&"herb": 4, &"cloth": 1, &"clay": 1}, "boost": [&"herb"], "tier": 3},
	{"no": "22", "key": "fang", "need": {&"bone": 4, &"gem": 1, &"flesh": 1}, "boost": [&"bone"], "tier": 3, "weapon": true},
	{"no": "23", "key": "smoke", "need": {&"flesh": 4, &"herb": 1, &"bone": 1}, "boost": [&"flesh"], "tier": 3},
	{"no": "24", "key": "chime", "need": {&"metal": 1, &"wood": 1, &"stone": 1, &"cloth": 1, &"herb": 1, &"gem": 1}, "boost": [&"gem"], "tier": 3, "weapon": true},
]
## 名字（玩家看得到：展柜旁的列表、战斗日志）
const NAMES := {
	"crossbow": {"zh": "连弩台", "en": "Crossbow Rack"},
	"wall": {"zh": "铁壁", "en": "Iron Wall"},
	"incense": {"zh": "回春香", "en": "Mending Incense"},
	"decoy": {"zh": "替身衣", "en": "Decoy Coat"},
	"cannon": {"zh": "碎晶炮", "en": "Shard Cannon"},
	"feast": {"zh": "猎宴", "en": "Hunt Feast"},
	"urn": {"zh": "封瓮", "en": "Sealed Urn"},
	"echo": {"zh": "留声机", "en": "Phonograph"},
	"ram": {"zh": "攻城锤", "en": "Battering Ram"},
	"flask": {"zh": "提神袋", "en": "Pick-me-up Pouch"},
	"grind": {"zh": "磨牙罐", "en": "Grinding Jar"},
	"quickdraw": {"zh": "快拔套", "en": "Quickdraw Sheath"},
	"clockwork": {"zh": "发条盒", "en": "Clockwork Box"},
	"wicker": {"zh": "藤编甲", "en": "Wicker Armor"},
	"pavise": {"zh": "重盾座", "en": "Pavise Stand"},
	"prism": {"zh": "散射镜", "en": "Scatter Prism"},
	"salve": {"zh": "药瓮", "en": "Salve Urn"},
	"banner": {"zh": "狩猎旗", "en": "Hunting Banner"},
	"hush": {"zh": "消音帷", "en": "Hushing Drape"},
	"rivet": {"zh": "铆钉带", "en": "Riveted Belt"},
	"antidote": {"zh": "解毒囊", "en": "Antidote Pouch"},
	"fang": {"zh": "兽牙串", "en": "Fang String"},
	"smoke": {"zh": "熏肉架", "en": "Smoking Rack"},
	"chime": {"zh": "百宝钟", "en": "Treasure Clock"},
}


static func combo_name(key: String) -> String:
	return UiText.pick(NAMES.get(key, {"zh": key, "en": key}))


## 选牌页接在【展品图录】牌面后面：已有 [param have] 级时，下一级开哪六条。满级是空串
static func next_text(have: int) -> String:
	if have >= 3:
		return ""
	var names: Array[String] = []
	for c in COMBOS:
		if int(c["tier"]) == have + 1:
			names.append(combo_name(String(c["key"])))
	return UiText.pick({"zh": "第%s级：%s。", "en": " Level %s: %s."}) % [
		UiText.pick({"zh": ["一", "二", "三"][have], "en": str(have + 1)}), UiText.pick({"zh": "、", "en": ", "}).join(names)]


## 开放到第几档：-1 = 都没开，0 = 01–06，1 / 2 / 3 = 再加图录前几级。暂停（改信）的按现有规则不算
static func opened(run: RunState) -> int:
	if run == null or run.character_id != &"collector":
		return -1
	var R := preload("res://core/run/role_rules.gd")
	if R.rank(run, "opening") <= 0:
		return -1
	return R.rank(run, "catalog")


## 展柜里各材质几件（展品之外的不算；没材质的不算）。
## [param demo]（COLLECTOR-07【实物演示】）：柜外正常装备着的武器、盾、防具、饰物也各算一件
static func counts(board: ItemContainer, demo: bool = false) -> Dictionary:
	var out := {}
	if board == null:
		return out
	var shown := Showcase_.exhibits(board)
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst == null or inst.def == null or not (shown.has(inst.uid) or (demo and in_use(inst))):
			continue
		var m := StringName(String(inst.def.material))
		if shown.has(inst.uid) and inst.def.id == RuleBreakers.BLANK and inst == RuleBreakers.blank(board as GridInventory):
			out[ANY] = 1
			continue
		if not MATERIALS.has(m):
			continue
		out[m] = int(out.get(m, 0)) + (maxi(1, inst.stack_count()) if shown.has(inst.uid) else 1)
	return out


## 【实物演示】认的柜外装备：四类装备，这一场真的在用（没标不参战、没用坏、不是借来的、不是休眠的信仰道具）
const WORN: Array[StringName] = [&"weapon", &"shield", &"armor", &"trinket"]


static func in_use(inst: ItemInstance) -> bool:
	return not inst.def.is_bag and not inst.is_issued() and inst.def.has_any_tag(WORN) and not inst.is_benched() and not inst.is_broken() \
		and not (FaithState.is_dormant(inst.def, &"") and not FaithState.keeps_base_layer(inst.def) and not FaithState.keeps_combat_when_dormant(inst.def))


static func _have(run: RunState) -> Dictionary:
	return counts(run.board, preload("res://core/run/role_rules.gd").rank(run, "demo") > 0)


## 这一条差几件（0 = 亮了）；柜里有【空白铭牌】少差一件
static func missing(combo: Dictionary, have: Dictionary) -> int:
	return maxi(0, _short(combo, have) - int(have.get(ANY, 0)))


static func _short(combo: Dictionary, have: Dictionary) -> int:
	var n := 0
	var need: Dictionary = combo["need"]
	for m in need:
		n += maxi(0, int(need[m]) - int(have.get(m, 0)))
	return n


## 这一条每种强化材质多了几件（各计到 [constant BOOST_CAP]）
static func boosts(combo: Dictionary, have: Dictionary) -> Dictionary:
	var out := {}
	var need: Dictionary = combo["need"]
	for m in combo["boost"]:
		out[m] = clampi(int(have.get(m, 0)) - int(need.get(m, 0)), 0, BOOST_CAP)
	if int(have.get(ANY, 0)) > 0 and _short(combo, have) == 0:     # 没拿铭牌凑数，就拿它强化一次
		for m in out:
			if out[m] < BOOST_CAP:
				out[m] += 1
				break
	return out


## 开放的、亮了的组合：键 → 强化 {材质: 次数}
static func lit(have: Dictionary, tier: int) -> Dictionary:
	var out := {}
	for c in COMBOS:
		if int(c["tier"]) <= tier and missing(c, have) == 0:
			out[String(c["key"])] = boosts(c, have)
	return out


## 战斗里用的数值（整数；百分比写成整数百分点，间隔写成毫秒）。表上的最低效果 + 每件强化
static func values(lit_: Dictionary) -> Dictionary:
	var v := {}
	for key in lit_:
		var b: Dictionary = lit_[key]
		match String(key):
			"crossbow":
				v[key] = {"arrows": 2, "dmg": 10 + int(b.get(&"metal", 0)), "every_ms": 4000 - 200 * int(b.get(&"wood", 0))}
			"wall":
				v[key] = {"armor": 18 + 3 * int(b.get(&"stone", 0))}
			"incense":
				v[key] = {"heal": 5 + int(b.get(&"herb", 0)), "every_ms": 4000}
			"decoy":
				v[key] = {"pct": 30 + 5 * int(b.get(&"leather", 0))}
			"cannon":
				v[key] = {"pct": 40 + 5 * int(b.get(&"gem", 0))}
			"feast":
				v[key] = {"dmg": 16 + 3 * int(b.get(&"bone", 0))}
			"urn":
				v[key] = {"heal": 16 + 3 * int(b.get(&"clay", 0))}
			"echo":
				v[key] = {"pct": 35 + 5 * int(b.get(&"gem", 0))}
			"ram":
				v[key] = {"strip": 6 + 2 * int(b.get(&"stone", 0))}
			"flask":
				v[key] = {"stamina": 3 + int(b.get(&"flesh", 0)), "gap_ms": 2000}
			"grind":
				v[key] = {"dmg": 8 + 2 * int(b.get(&"bone", 0)), "gap_ms": 3000}
			"quickdraw":
				v[key] = {"pct": 15 + 3 * int(b.get(&"cloth", 0))}
			"clockwork":
				v[key] = {"dmg": 12 + 2 * int(b.get(&"metal", 0)), "every": 4}
			"wicker":
				v[key] = {"armor": 3 + int(b.get(&"wood", 0)), "gap_ms": 2000}
			"pavise":
				v[key] = {"armor": 12 + 2 * int(b.get(&"stone", 0))}
			"prism":
				v[key] = {"extra": int(b.get(&"gem", 0))}
			"salve":
				v[key] = {"cap": 4 + int(b.get(&"clay", 0))}
			"banner":
				v[key] = {"pct": 8 + 2 * int(b.get(&"flesh", 0))}
			"hush":
				v[key] = {"times": 1 + int(b.get(&"cloth", 0))}
			"rivet":
				v[key] = {"cut": 2 + int(b.get(&"leather", 0))}
			"antidote":
				v[key] = {"stacks": 2, "every_ms": 5000 - 500 * int(b.get(&"herb", 0))}
			"fang":
				v[key] = {"dmg": 6 + 2 * int(b.get(&"bone", 0))}
			"smoke":
				v[key] = {"heal": 12 + 2 * int(b.get(&"flesh", 0))}
			"chime":
				v[key] = {"pct": 12 + 3 * int(b.get(&"gem", 0)), "every_ms": 6000}
	return v


## 开战前锁定：把这一场亮着的组合和数值写进玩家的 [CombatantSpec]（没开放 / 一条都没亮就不写）
static func compile(run: RunState, spec: CombatantSpec) -> void:
	var tier := opened(run)
	if tier < 0 or spec == null:
		return
	var v := values(lit(_have(run), tier))
	if not v.is_empty():
		spec.exhibit = v


## 棋盘上有没有柜外武器（不是展品的武器）
static func has_outside_weapon(board: ItemContainer) -> bool:
	if board == null:
		return false
	var shown := Showcase_.exhibits(board)
	for raw in board.items():
		var inst := raw as ItemInstance
		if inst != null and inst.def != null and inst.def.has_tag(&"weapon") and not shown.has(inst.uid):
			return true
	return false


## 展柜旁的列表：已亮的和差一件就亮的（开放的才列），按编号。[{key, no, lit, missing, boosts, needs_weapon}]
static func board_rows(run: RunState) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var tier := opened(run)
	if tier < 0:
		return out
	var have := _have(run)
	var armed := has_outside_weapon(run.board)
	for c in COMBOS:
		if int(c["tier"]) > tier:
			continue
		var miss := missing(c, have)
		if miss > 1:
			continue
		out.append({"key": String(c["key"]), "no": String(c["no"]), "lit": miss == 0, "missing": miss,
			"boosts": boosts(c, have) if miss == 0 else {}, "needs_weapon": bool(c.get("weapon", false)) and not armed})
	return out
