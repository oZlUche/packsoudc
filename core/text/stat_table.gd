## 463（作者 12-06）：百科「基础属性」一页 —— 所有属性一张表：名称 / 大致说明 / 相关正面状态 / 相关负面状态。
## 名称从 [constant Glossary.STAT_NAMES] 读（用词改了跟着改），状态名从 [StatAxes]、buff 定义与固定词条读，这里只写说明和对应关系。
## 状态的写法：`+轴` 正向那一名、`-轴` 负向那一名（[method StatAxes.name_of]）、`buff:id`、`term:词条键`
class_name StatTable
extends RefCounted

const ROWS := [
	{"stat": "max_hp", "text": {"zh": "能承受多少伤害，归零即倒下。", "en": "How much damage you can take; at zero you fall."},
		"good": ["+max_hp"], "bad": ["-max_hp"]},
	{"stat": "regen_hp", "text": {"zh": "战斗中每秒恢复的生命。", "en": "Health recovered every second in battle."},
		"good": ["+regen_hp", "+regen_hp_pct"], "bad": ["-regen_hp", "-regen_hp_pct"]},
	{"stat": "max_armor", "text": {"zh": "先于生命被扣的一层，开战时充满，不会自己恢复。", "en": "A layer lost before Health; full at the start of battle, never recovers on its own."},
		"good": [], "bad": []},
	{"stat": "block", "text": {"zh": "每次受到物理攻击固定减少的伤害，只算最高的一个来源。", "en": "Flat reduction on every physical attack taken; only the highest source counts."},
		"good": ["+block"], "bad": ["-block"]},
	{"stat": "aegis", "text": {"zh": "每次受到攻击（物理和三种元素）固定减少的伤害，和格挡只算较高的一个。", "en": "Flat reduction on every attack taken (Physical and the three elements); only the higher of it and Block counts."},
		"good": [], "bad": []},
	{"stat": "max_stamina", "text": {"zh": "耐力最多能存多少。", "en": "The most Stamina you can hold."},
		"good": [], "bad": ["term:超重"]},
	{"stat": "regen_stamina", "text": {"zh": "每秒恢复的耐力。", "en": "Stamina recovered every second."},
		"good": ["+regen_stamina"], "bad": ["-regen_stamina", "term:吃力", "term:超重"]},
	{"stat": "stamina_cost", "text": {"zh": "武器每次出手花掉的耐力。", "en": "Stamina a weapon spends on each use."},
		"good": ["+stamina_cost"], "bad": ["-stamina_cost", "buff:numb"]},
	{"stat": "haste", "text": {"zh": "出手速度的倍率，越高冷却越短。", "en": "A multiplier on use speed; the higher it is, the shorter the Cooldown."},
		"good": ["+attack_speed"], "bad": ["-attack_speed", "term:吃力", "term:超重"]},
	{"stat": "cooldown", "text": {"zh": "两次出手之间的秒数。", "en": "Seconds between two uses."},
		"good": [], "bad": ["buff:chill"]},
	{"stat": "damage", "text": {"zh": "道具每次出手造成的伤害。", "en": "Damage an item deals on each use."},
		"good": ["+damage_dealt"], "bad": ["-damage_dealt"]},
	{"name": {"zh": "受到的伤害", "en": "Damage taken"}, "text": {"zh": "自己受到的最终伤害的倍率。", "en": "A multiplier on the final damage you take."},
		"good": ["-damage_taken"], "bad": ["+damage_taken", "buff:virulent"]},
	{"stat": "crit_chance", "text": {"zh": "一次出手打出暴击的概率。", "en": "The chance a use lands a critical hit."},
		"good": ["+crit_chance"], "bad": ["-crit_chance"]},
	{"stat": "crit_damage", "text": {"zh": "暴击时伤害的倍率。", "en": "The damage multiplier on a critical hit."},
		"good": ["+crit_damage"], "bad": ["-crit_damage"]},
	{"dtype": "physical", "text": {"zh": "造成的物理伤害的倍率。", "en": "A multiplier on Physical damage you deal."},
		"good": ["+physical_damage"], "bad": ["-physical_damage"]},
	{"dtype": "fire", "text": {"zh": "造成的火焰伤害的倍率。", "en": "A multiplier on Fire damage you deal."},
		"good": ["+fire_damage"], "bad": ["-fire_damage"]},
	{"dtype": "ice", "text": {"zh": "造成的冰霜伤害的倍率。", "en": "A multiplier on Ice damage you deal."},
		"good": ["+ice_damage"], "bad": ["-ice_damage"]},
	{"dtype": "lightning", "text": {"zh": "造成的雷电伤害的倍率。", "en": "A multiplier on Lightning damage you deal."},
		"good": ["+lightning_damage"], "bad": ["-lightning_damage"]},
	{"dtype": "poison", "text": {"zh": "造成的毒素伤害的倍率。", "en": "A multiplier on Toxin damage you deal."},
		"good": ["+poison_damage"], "bad": ["-poison_damage"]},
	{"stat": "max_mana", "text": {"zh": "法力最多能存多少，法杖出手要花。", "en": "The most Mana you can hold; staves spend it."},
		"good": ["+max_mana"], "bad": ["-max_mana"]},
	{"stat": "regen_mana", "text": {"zh": "每秒恢复的法力。", "en": "Mana recovered every second."},
		"good": [], "bad": []},
]

## 作者 12-06：表格要有线条方框 —— 每格一圈细线（黄铜色，和页标题下那道线同色系），表头一层深底
const BORDER := "#9c8350"
const HEAD_BG := "#3a342b"
const TITLE := {"zh": "基础属性", "en": "Basic stats"}
const HEAD := {"zh": ["属性", "说明", "正面状态", "负面状态"], "en": ["Stat", "What it does", "Boosted by", "Hindered by"]}


static func row_name(row: Dictionary) -> String:
	if row.has("stat"):
		return Glossary.stat_name(StringName(String(row["stat"])))
	if row.has("dtype"):
		var n := DamageTypes.name_of(StringName(String(row["dtype"])))
		return n + ("伤害" if UiText.lang == "zh" else " damage")
	return UiText.pick(row.get("name", null), "")


## 一个状态引用 → 名字（找不到的给空，不上表）
static func ref_name(ref: String) -> String:
	if ref.begins_with("+") or ref.begins_with("-"):
		var axis := StringName(ref.substr(1))
		return StatAxes.name_of(axis, -1 if ref.begins_with("-") else 1) if StatAxes.has(axis) else ""
	if ref.begins_with("term:"):
		var key := ref.trim_prefix("term:")
		return Glossary.term_name(key) if Glossary.TERMS.has(key) else ""
	if ref.begins_with("buff:"):
		var path := ContentPaths.asset_file("buffs", ref.trim_prefix("buff:"))
		var d := load(path) as BuffDef if ResourceLoader.exists(path) else null
		return Names.of(d) if d != null else ""
	return ""


static func refs_text(refs: Array, whole: Callable = Callable()) -> String:
	var out: Array[String] = []
	for r in refs:
		var n := ref_name(String(r))
		if n != "":
			out.append(String(whole.call(n)) if whole.is_valid() else n)
	return "、".join(out) if UiText.lang == "zh" else ", ".join(out)


## 整页正文：BBCode 表格，四列。[param whole]：名字整个链到它那一页（没有页原样返回）；[param body]：说明那一格里认得的词画链接。
## 名称、状态两列只认整词 —— 「耐力上限」不会被切成「耐力」链接 + 「上限」
static func page_text(whole: Callable = Callable(), body: Callable = Callable()) -> String:
	var head: Array = HEAD.get(UiText.lang, HEAD["zh"])
	var ratios := [2, 4, 3, 3]
	var s := "[font_size=17][table=4]"
	for i in 4:
		s += "[cell expand=%d padding=6,6,8,6 border=%s bg=%s][b]%s[/b][/cell]" % [ratios[i], BORDER, HEAD_BG, head[i]]
	for row in ROWS:
		var name := row_name(row)
		var desc := UiText.pick(row["text"], "")
		var cells := [String(whole.call(name)) if whole.is_valid() else name, String(body.call(desc)) if body.is_valid() else desc,
			refs_text(row["good"], whole), refs_text(row["bad"], whole)]
		for i in 4:
			var c := String(cells[i])
			s += "[cell expand=%d padding=6,6,8,6 border=%s]%s[/cell]" % [ratios[i], BORDER, c if c != "" else "—"]
	return s + "[/table][/font_size]"
