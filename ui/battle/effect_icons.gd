## 175 补 5.5：对阵面板效果栏的图标 —— 按格子 id 的约定取图，内容数据不记路径。
## 白色单色线稿按 [method tint_of] 着色；保底的中毒 / 流血整张换成彩色成品（`<id>_guard.png`，不着色）。
## 取不到图返回 null，[CombatantPanel] 照旧画名字的第一个字 —— 缺图不报错，图标可以分批到
class_name EffectIcons
extends RefCounted

## 图标目录（`<buff id>.png`、`axis_<轴>_pos/neg.png`、`system_overtime.png`、`system_block.png`）。测试指到别处走首字退路
static var art_dir := "res://assets/ui/effects/"
## 作者 10-15：按 28×28 显示（源图 56，高分屏 2 倍），不画方格底和外框
const SIZE := 28.0
## 反应产物没有自己的元素，按美术定的色系：燃血跟灼伤，菌血、剧毒跟中毒
const PRODUCT_STYLES := {&"scorched_blood": "scorch", &"fungal_blood": "poison", &"virulent": "poison"}

## 信仰徽记（常驻的信仰格用；和顶栏信仰挂件同一套 32 px 彩色图）
const FAITH_DIR := "res://assets/ui/faith/"
const FAITH_PREFIX := "faith:"
## 牌的图标（升级选牌的圆章里那张，白色线稿）：一局 buff 格、神的牌格有就用
const CARD_DIR := "res://assets/ui/level/"
const CARD_PREFIXES := ["run_buff:", "card:"]

static var _cache: Dictionary = {}


## 这一格的图（[param stacks] 是轴格的带符号层数，按增益 / 减益分两张；[param guard] > 0 时先找 `<id>_guard.png`）；没有返回 null。
## 被动条目永远没有图
static func of(chip_id: String, stacks: int = 0, guard: int = 0) -> Texture2D:
	var name := file_of(chip_id, stacks)
	if name == "":
		return null
	if guard > 0:
		var g := _load(name + "_guard")
		if g != null:
			return g
	return _load(name)


## 常驻格（[PassiveNote]）的图：开战带进来的轴层数（`axis:<轴>`）用那条轴的增益 / 减益图，
## 信仰格（`faith:<神>`）用那位神的徽记（`assets/ui/faith/<神>.png`，彩色，不着色），
## 一局 buff / 神的牌有牌面图标（`assets/ui/level/<id>.png`）就用；别的常驻格没有图，画首字
static func of_passive(note: PassiveNote) -> Texture2D:
	if note == null:
		return null
	var pid := String(note.id)
	if pid.begins_with(CombatantPanel.AXIS_PREFIX):
		return of(pid, note.axis_stacks)
	if pid.begins_with(FAITH_PREFIX):
		return _load_path(FAITH_DIR.path_join(pid.substr(FAITH_PREFIX.length()) + ".png"))
	if note.item != null:     # 458：饱食格画那件食物
		return ItemPainter.art_of(note.item)
	if pid == "base_bonus" or pid == "encumbrance":     # 基础属性加成、负重：`effects/passive_<id>.png`（美术出了就显示）
		return _load("passive_" + pid)
	for prefix in CARD_PREFIXES:     # 局内成长牌 / 神的牌：有自己的牌面图标（`level/<id>.png`，升级选牌那套）就用
		if pid.begins_with(prefix):
			var cid := pid.substr(String(prefix).length())
			for file: String in [cid, cid.trim_suffix("_up")]:     # 升级牌（`_up`）没单画就用原牌的图
				var own := CARD_DIR.path_join(file + ".png")
				if ResourceLoader.exists(own):
					return _load_path(own)
			return null
	return null


## 常驻格的图是不是彩色成品（信仰徽记，不着色）
static func passive_full_color(note: PassiveNote) -> bool:
	return note != null and String(note.id).begins_with(FAITH_PREFIX) and of_passive(note) != null


## 常驻轴格是不是减益（规矩同 [method CombatantPanel.is_bad_axis]：受到伤害轴正层是易伤，别的轴负层是减益）
static func passive_is_bad(note: PassiveNote) -> bool:
	if note != null and note.id == &"encumbrance":     # 负重是减益，按减益红着色
		return true
	if note == null or not String(note.id).begins_with(CombatantPanel.AXIS_PREFIX):
		return false
	var axis := CombatantPanel.axis_of(String(note.id))
	return note.axis_stacks > 0 if axis == StatAxes.DAMAGE_TAKEN else note.axis_stacks < 0


## 这一格有保底时用不用彩色成品（成品不着色）
static func is_guard_art(chip_id: String, stacks: int, guard: int) -> bool:
	var name := file_of(chip_id, stacks)
	return guard > 0 and name != "" and _load(name + "_guard") != null


## 还没有自己图的状态先借一张意思相近的（ELITE-02 抱炉人的火盆、TRINKET-01 蜡烛头和慢沙、MAP06-C 树胶、BREW-01 酒水）
const BORROWED := {"brazier_stoked": "axis_fire_damage_pos", "brazier_damp": "axis_fire_damage_neg", "brazier_out": "chill",
	"candle_light": "axis_damage_dealt_pos", "slow_sand": "axis_attack_speed_pos", "night_rush": "axis_attack_speed_pos",
	"resin": "axis_block_pos", "barnacle": "axis_block_pos", "mailed_guard": "axis_block_pos",
	"caltrops": "bleed", "lime_blind": "axis_damage_dealt_neg", "unseen_step": "axis_damage_taken_pos",
	"wine_warmth": "axis_attack_speed_pos", "aged_wine_warmth": "axis_attack_speed_pos", "mead_balm": "axis_regen_hp_pos", "aged_mead_balm": "axis_regen_hp_pos", "stout_haze": "axis_attack_speed_neg",
	"cider_numb": "axis_attack_speed_neg", "aged_cider_numb": "axis_attack_speed_neg"}     # BREW-01


## 格子 id → 文件名（不带扩展名）；被动条目空
static func file_of(chip_id: String, stacks: int = 0) -> String:
	if chip_id.begins_with(CombatantPanel.PASSIVE_PREFIX) or chip_id == "":
		return ""
	if chip_id.begins_with(CombatantPanel.AXIS_PREFIX):
		# 作者 10-17：颜色和箭头只表示是不是增益 —— pos 图是增益的上箭头、neg 图是减益的下箭头。
		# 受到伤害这条轴正层是易伤（减益），所以反过来取；轴的内部正负不动
		var axis := CombatantPanel.axis_of(chip_id)
		var good := stacks <= 0 if axis == StatAxes.DAMAGE_TAKEN else stacks >= 0
		return "axis_%s_%s" % [axis, "pos" if good else "neg"]
	if chip_id.begins_with("system:"):
		return "system_" + chip_id.substr("system:".length())
	return String(BORROWED.get(chip_id, chip_id))


## 单色图的颜色：元素状态与反应产物用补 5.4 的关键词色，其余按组（0 系统 / 1 减益 / 2 增益）
static func tint_of(chip_id: String, def: BuffDef, group: int) -> Color:
	var style := ""
	if PRODUCT_STYLES.has(StringName(chip_id)):
		style = PRODUCT_STYLES[StringName(chip_id)]
	elif def != null and Glossary.status_style(def) != "term":
		style = Glossary.status_style(def)
	if style != "":
		return UiPalette.style_color(style)
	if group == 0:
		return CombatantPanel.SYSTEM_COLOR
	return UiPalette.HP if group == 1 else UiPalette.ARMOR


static func _load(name: String) -> Texture2D:
	return _load_path(art_dir.path_join(name + ".png"))


static func _load_path(path: String) -> Texture2D:
	if not _cache.has(path):
		_cache[path] = HudIcon.load_art(path)
	return _cache[path]


## 测试换了 [member art_dir] 后清缓存
static func clear_cache() -> void:
	_cache.clear()
