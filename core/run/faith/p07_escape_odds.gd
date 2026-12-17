## P07-L2-16 A1 · 01S5 趁乱脱身的概率：按本次遭遇累计偷到的原始实格、整理后的负重档位和本场探头算一个整数百分比。
##
## 只读：章节的负重档位（[EncumbranceRules]，分界按上限乘倍数算，不写死 57 / 76 / 105）和调用方给的负重、上限。
## 纯函数：不生成物品、不改状态、不碰正式随机流。判定（0～99 取样）、确认锁定和去向在 A2。
##
## | 整理后负重 | 累计单格 | 2～3 格 | 4 格以上 |
## | 轻装（第 0 级） | 75 | 60 | 45 |
## | 吃力（第 1 级），或负重关闭、上限无效 | 65 | 50 | 35 |
## | 超重及以上（第 2 级起） | 50 | 35 | 20 |
## 本场有效探头再加 10（付 1、2、3 点都只加 10），封顶 85。暗记不加，踩点不影响脱身。
class_name P07EscapeOdds
extends RefCounted

## 累计实格三档
const CELL_ONE := "one"
const CELL_SMALL := "small"
const CELL_BIG := "big"
const CELL_TIERS: Array[String] = [CELL_ONE, CELL_SMALL, CELL_BIG]

## 负重三行
const LOAD_LIGHT := "light"
const LOAD_STRAIN := "strain"
const LOAD_HEAVY := "heavy"
const LOAD_ROWS: Array[String] = [LOAD_LIGHT, LOAD_STRAIN, LOAD_HEAVY]

## 为什么落在这一行（"" = 按档位）
const LOAD_BY_LEVEL := ""
const LOAD_OFF := "off"
const LOAD_NO_CAP := "no_cap"

const BASE := {
	LOAD_LIGHT: [75, 60, 45],
	LOAD_STRAIN: [65, 50, 35],
	LOAD_HEAVY: [50, 35, 20],
}
const PROBE_BONUS := 10
const CAP := 85

## 结果
const X_OK := ""
const X_NONE := "none"
const REASONS: Array[String] = [X_NONE]


#region cells
## 累计实格的档：1 格、2～3 格、4 格以上（0 格不在表里）
static func cell_tier(cells: int) -> String:
	if cells <= 1:
		return CELL_ONE
	return CELL_SMALL if cells <= 3 else CELL_BIG


## 本次遭遇偷到的原始实格：L2-15 拿走记录（`{key, enc, cells, ...}`）里遭遇号为 [param enc] 的，每件按身份只算一次。
## 丢掉、旋转、压缩都不改这些记录，所以都不减。[param enc] < 0 = 全部遭遇
static func stolen_cells(taken: Array, enc: int = -1) -> int:
	var seen := {}
	var total := 0
	for raw in taken:
		var row := raw as Dictionary
		if row.is_empty() or (enc >= 0 and int(row.get("enc", -1)) != enc):
			continue
		var key := String(row.get("key", ""))
		if key == "" or seen.has(key):
			continue
		seen[key] = true
		total += maxi(0, int(row.get("cells", 0)))
	return total
#endregion


#region load
## 负重落在哪一行：[param rules] 为空（负重关闭）或上限 ≤ 0 都按吃力那一行；否则按章节档位，第 0 级轻装、第 1 级吃力、
## 第 2 级起超重那一行
static func load_row(weight: int, capacity: int, rules: EncumbranceRules) -> Dictionary:
	if rules == null:
		return {"row": LOAD_STRAIN, "level": -1, "why": LOAD_OFF}
	if capacity <= 0:
		return {"row": LOAD_STRAIN, "level": -1, "why": LOAD_NO_CAP}
	var level := rules.level_of(weight, capacity)
	var row := LOAD_LIGHT if level == 0 else (LOAD_STRAIN if level == 1 else LOAD_HEAVY)
	return {"row": row, "level": level, "why": LOAD_BY_LEVEL}


## 每一级开始的负重（第 1 级起，严格大于上限乘倍数）：上限 48 的标准档位 = [58, 77, 106]
static func level_starts(capacity: int, rules: EncumbranceRules) -> Array[int]:
	var out: Array[int] = []
	if rules == null or capacity <= 0:
		return out
	for lv in rules.levels:
		out.append(floori(float(capacity) * lv.over) + 1)
	return out


## 从正式局只读负重、上限和章节档位（不改任何东西）
static func load_of(run: RunState) -> Dictionary:
	if run == null:
		return {"weight": 0, "capacity": 0, "rules": null}
	return {"weight": run.carry_weight(), "capacity": run.carry_capacity(), "rules": run.encumbrance}
#endregion


#region odds
## 探头只看本场有没有成功付过（1、2、3 点一样）
static func probe_counts(probe_paid: int) -> bool:
	return probe_paid > 0


## 概率。[param q]：`cells` 累计实格、`weight` 整理后的负重、`capacity` 上限、`rules` 章节档位（可为空）、
## `probe` 本场探头已付点数；`marks`（暗记）、`case`（踩点）可以带，但都不改结果。
## 返回 `{pct, base, bonus, cells, cell_tier, weight, capacity, row, level, load_why, why}`；0 格 why = none、pct = 0
static func odds(q: Dictionary) -> Dictionary:
	var cells := int(q.get("cells", 0))
	var weight := int(q.get("weight", 0))
	var capacity := int(q.get("capacity", 0))
	var rules: EncumbranceRules = q.get("rules", null)
	var lr := load_row(weight, capacity, rules)
	var out := {"cells": cells, "weight": weight, "capacity": capacity, "row": lr["row"], "level": lr["level"],
		"load_why": lr["why"], "cell_tier": cell_tier(cells), "base": 0, "bonus": 0, "pct": 0, "why": X_OK,
		"estimate": bool(q.get("estimate", false))}
	if cells < 1:
		out["why"] = X_NONE
		return out
	var base: int = (BASE[lr["row"]] as Array)[CELL_TIERS.find(cell_tier(cells))]
	var bonus := PROBE_BONUS if probe_counts(int(q.get("probe", 0))) else 0
	out["base"] = base
	out["bonus"] = bonus
	out["pct"] = clampi(base + bonus, 0, CAP)
	return out


## 候选时只预计：把还没拿的这件（`{cells, weight}`）加到累计实格和负重上看一眼，标 estimate
static func estimate(q: Dictionary, candidate: Dictionary) -> Dictionary:
	var p := q.duplicate()
	p["cells"] = int(q.get("cells", 0)) + int(candidate.get("cells", 0))
	p["weight"] = int(q.get("weight", 0)) + int(candidate.get("weight", 0))
	p["estimate"] = true
	return odds(p)


## 整理回原页后按实际：[param cells] 已含刚拿的这件，[param weight] 是整理后背包的真实负重（这件已在包里，不再加一次）
static func after_tidy(q: Dictionary) -> Dictionary:
	var p := q.duplicate()
	p["estimate"] = false
	return odds(p)
#endregion


#region text
const TEXT := {
	"zh": {
		"card": "趁乱脱身",
		CELL_ONE: "单格",
		CELL_SMALL: "2～3 格",
		CELL_BIG: "4 格以上",
		LOAD_LIGHT: "轻装",
		LOAD_STRAIN: "吃力",
		LOAD_HEAVY: "超重",
		LOAD_OFF: "不算负重",
		LOAD_NO_CAP: "上限无效",
		X_NONE: "这次还没偷到东西",
		"rate": "趁乱脱身 %d%%",
		"rate_est": "趁乱脱身约 %d%%",
		"parts": " · %s · 偷到 %d 格 · 基础 %d%%%s",
		"probe": " · 探头 +%d%%",
		"load": "负重 %d · %s",
		"load_next": "负重 %d · %s（%d 起%s）",
		"load_no_cap": "负重 %d · 上限无效",
		"detail": "负重上限 %d：%s",
		"detail_step": "%d 起%s",
	},
	"en": {
		"card": "Vanish in the Fuss",
		CELL_ONE: "one cell",
		CELL_SMALL: "2-3 cells",
		CELL_BIG: "4+ cells",
		LOAD_LIGHT: "Light",
		LOAD_STRAIN: "Burdened",
		LOAD_HEAVY: "Overloaded",
		LOAD_OFF: "load not counted",
		LOAD_NO_CAP: "no valid capacity",
		X_NONE: "Nothing stolen in this fight yet",
		"rate": "Vanish in the Fuss %d%%",
		"rate_est": "Vanish in the Fuss about %d%%",
		"parts": " · %s · cells stolen: %d · base %d%%%s",
		"probe": " · probe +%d%%",
		"load": "load %d · %s",
		"load_next": "load %d · %s (%s from %d)",
		"load_no_cap": "load %d · no valid capacity",
		"detail": "Load capacity %d: %s",
		"detail_step": "%s from %d",
	},
}


static func text(key: String, lang: String = "zh") -> String:
	var t: Dictionary = TEXT.get(lang, TEXT["zh"])
	return String(t.get(key, key))


## 负重那一段（Codex action-a1 第 8 答：数值和档位都写，如「负重 55 · 轻装（58 起吃力）」）：按章节档位给下一级从多少起；
## 最高一级只写名字；不算负重 / 上限无效说明原因
static func load_name(r: Dictionary, rules: EncumbranceRules, lang: String = "zh") -> String:
	var why := String(r["load_why"])
	if why == LOAD_OFF:
		return text(LOAD_OFF, lang)
	if why == LOAD_NO_CAP:
		return text("load_no_cap", lang) % int(r["weight"])
	var level := maxi(0, int(r["level"]))
	var here := level_name(rules, level, lang)
	var starts := level_starts(int(r["capacity"]), rules)
	if level >= starts.size():
		return text("load", lang) % [int(r["weight"]), here]
	var next := level_name(rules, level + 1, lang)
	if lang == "en":
		return text("load_next", lang) % [int(r["weight"]), here, next, starts[level]]
	return text("load_next", lang) % [int(r["weight"]), here, starts[level], next]


## 第 [param level] 级的名字：第 0 级「轻装」，其余用章节档位自己的名字
static func level_name(rules: EncumbranceRules, level: int, lang: String = "zh") -> String:
	if level <= 0 or rules == null or rules.row(level) == null:
		return text(LOAD_LIGHT, lang)
	return Names.of(rules.row(level), lang)


## 详情：上限与每一级从多少起（「负重上限 48：58 起吃力、77 起超重、106 起寸步难行」）；不算负重 / 上限无效同 [method load_name]
static func detail(r: Dictionary, rules: EncumbranceRules, lang: String = "zh") -> String:
	if String(r["load_why"]) != LOAD_BY_LEVEL:
		return load_name(r, rules, lang)
	var steps := PackedStringArray()
	var starts := level_starts(int(r["capacity"]), rules)
	for i in starts.size():
		if lang == "en":
			steps.append(text("detail_step", lang) % [level_name(rules, i + 1, lang), starts[i]])
		else:
			steps.append(text("detail_step", lang) % [starts[i], level_name(rules, i + 1, lang)])
	return text("detail", lang) % [int(r["capacity"]), ("、" if lang == "zh" else ", ").join(steps)]


## 一行给玩家看的概率（「趁乱脱身 75% · 负重 55 · 轻装（58 起吃力） · 偷到 1 格 · 基础 75%」）；0 格给原因
static func line(r: Dictionary, rules: EncumbranceRules, lang: String = "zh") -> String:
	if String(r["why"]) != X_OK:
		return text(String(r["why"]), lang)
	var head := text("rate_est" if bool(r.get("estimate", false)) else "rate", lang) % int(r["pct"])
	var probe := text("probe", lang) % int(r["bonus"]) if int(r["bonus"]) > 0 else ""
	return head + text("parts", lang) % [load_name(r, rules, lang), int(r["cells"]), int(r["base"]), probe]
#endregion
