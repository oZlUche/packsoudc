## 道具的悬浮说明（084，作者定）：名、稀有度、标签、效果；有增益 / 受益 / 装载槽的写槽的效果；包写包的格数与包体加成；信仰道具写按阶解锁的加成。
## 087：说明里的名词是**词条**（[Glossary]）：主文字只写词，悬浮窗钉住后停在词上开子窗看具体效果（170 §3，原来的侧边小窗取消）。
##
## 170（作者定）：版式 A —— 分三块：头（名字粗体 18、副行稀有度 · 标签、说明斜体）/ 正文（一行一条，行首图标）/ 脚注（金币、秤砣、套装）。
## 武器写「每 X 秒造成 Y 点伤害，消耗 Z 耐力」，战斗栏列伤害、攻击速度、耐力和每秒伤害；带色的字一律描边（深底白字）。
## 171：增益 / 受益 / 装载句由字段生成（[AdjacencyText]）。
##
## 纯文字（BBCode），画是 [HoverTip] 的事。周期与伤害从编译结果取：一件在棋盘上就按它此刻的邻接 / 包体加成算，
## 不在棋盘上（地上、战利品）就单独编一遍 —— 和真打出来的是同一份编译（4.2）
class_name ItemTooltip
extends RefCounted

## 稀有度的名字，下标即稀有度；颜色见 [ItemPainter.RARITY_COLORS]（白 / 绿 / 蓝 / 紫 / 金 / 红）
const RARITY_NAMES := ["普通", "优良", "稀有", "史诗", "传说", "神话"]
## 物品提示的基础字号：标题、分类、背景说明、效果与辅助读数。
const NAME_SIZE := 24
const SUB_SIZE := 18
const DESC_SIZE := 16
const BODY_SIZE := 20
const FOOT_SIZE := 18
## 170：行首图标里还没有图的那一种写的字（221 F1：[UiText] 键，按当前语言取）；图标本身链到格位的词条，钉住后停上去能看解释
const ICONS := {"enchant": "tip.icon_enchant"}
## 417：「战斗」小节的行首图标（沙漏是占位，美术出正式图后换）
const FIGHT_ICONS := {
	"damage": "res://assets/ui/tags/weapon.png",
	"period": "res://assets/ui/cost_time.png",
	"stamina": "res://assets/ui/stats_strip/seal_stamina.png",
	"power": "res://assets/ui/stats_strip/seal_special.png",
	"dps": "res://assets/ui/stats_strip/seal_dps.png",
}
const ICON_TERMS := {"grant": "增益槽", "receive": "受益槽", "load": "装载槽"}
## 221 F1：格位词条（id 是中文词条名，不动）给人看的名字
const ICON_TERM_NAMES := {"增益槽": "tip.slot_grant", "受益槽": "tip.slot_receive", "装载槽": "tip.slot_load"}

## 096（作者定）：信仰状态的探针 —— 局里由 [GameFlow] 接上，返回 `{"active": 激活的信仰 id}`；
## 没接（基地、沙盒、测试）返回空字典。信仰加成的词条按它上色：**生效的白、没生效的灰**；没有探针一律按原色写
static var faith_probe: Callable = Callable()
## 当前玩家棋盘的实战编译结果，用于显示局内加成。
static var player_spec_probe: Callable = Callable()
## 256：这一局按标签打折的重量（[member RunContext.weight_pct]）；没接 = 不打折
static var weight_probe: Callable = Callable()
## TECH-TREE-03【驮架】：一局里现在减了哪几件（[method RunState.haul_frame]）；不在局里不写
static var frame_probe: Callable = Callable()
## BAG-EVEN-02：这张图还能免几步回头路（折返包）；不在局里没有
static var back_probe: Callable = Callable()
## KIT-01：局内器具的一句（封蜡秤记下的价、「本图只有一家店」）—— `func(inst) -> String`；没接 = 不写
static var kit_probe: Callable = Callable()
## SKILL-HUNDRED-01：拿了【百器成招】时一件东西出哪一招（`func(inst) -> String`；没接 / 不出招 = 空）
static var hundred_probe: Callable = Callable()
## 408（作者 12-12）：拿了蛮神【啖肉吮血】时一件【血肉】的三样 —— `{"eat": 吃了给什么 [[名称, 数值]…], "sell": 带回基地卖多少}`；吃不了 / 没接 = 空
static var flesh_probe: Callable = Callable()
## GLOVE-01：穿着的靴子这一图还剩几次（`func(inst) -> Dictionary`，[method BootsRun.left]）。没有局 = 不写
static var boots_probe: Callable = Callable()
## 委托道具交给谁、交到哪（`func(inst) -> [[名称, 内容]…]`，[HandOver]）；没接 = 只写定死的那部分，不写这一局的收货点
static var hand_probe: Callable = Callable()
## PAGES-02：包每第几次走到新地方免一步（ItemDef → int，挎包变好后比表里早一次）；没接上照表里的写
static var new_place_probe: Callable = Callable()
## STAR-ELEM-01：这一局的棋盘（`func() -> GridInventory`）—— 带着星轨仪时，悬停哪里的道具都写它在星轨上算哪一种
static var star_probe: Callable = Callable()
## STAR-READ-01：星轨仪、经尺说明里的三段（`func() -> [[{id, name, text}…], [{id, at}…], [id…]]`，不会读 = 空）
static var star_page_probe: Callable = Callable()
## 压暗的那一段，一行放几条：次序几枚 → 几条
const STAR_ROW := {2: 4, 3: 3, 4: 2, 5: 2}
const StarItems := preload("res://core/inventory/star_items.gd")
## 星轨四种元素的行首图标：和晶石的火、冰、雷用同一张，地用石头
const STAR_ICONS := {"A": "stone", "B": "ice", "C": "fire", "D": "lightning"}
const DIM_HEX := "8b93a1"
## 作者 11-27 定稿（71）：「下锅」小节的颜色 —— 标题黄铜、数金色、角色名灰、角色实得浅、器官好处绿 / 代价红
const POT_TITLE := "#C9A04E"
const POT_VAL := "#FFC928"
const POT_WHO := "#A89F8A"
const POT_WHO_VAL := "#E6DCC6"
const POT_GOOD := "#8FD16A"
const POT_BAD := "#E8A08A"
## 320 A9：侵蚀那一行的红
const DANGER_HEX := "b0413e"
static var _sets: SetDatabase = null


## 现在的信仰状态；没探针 / 不在局里是空
static func faith_status() -> Dictionary:
	if not faith_probe.is_valid():
		return {}
	var v: Variant = faith_probe.call()
	return v if v is Dictionary else {}


## 096：这一条赐福效果现在生效没有：这件的神正是有效信仰（作者 2026-11-30：不再看信力阶）
static func bonus_lit(def: ItemDef, b: FaithBonus, status: Dictionary) -> bool:
	return b != null and faith_lit(def, status)


## 107（作者定）：这件道具的信仰现在是不是激活的 —— 信仰相关的行按它上色（亮 = 生效、灰 = 休眠或还没激活）。
## 局外（没探针）一律按没激活算，局外本来就不上色
static func faith_lit(def: ItemDef, status: Dictionary) -> bool:
	if status.is_empty() or def == null or not def.has_faith():
		return false
	var active := StringName(String(status.get("active", "")))
	return active != &"" and def.faith_tag() == FaithTags.PREFIX + String(active)


## [param board] 给了且道具在上面就按棋盘编译；否则单独编。只要文字（三块连起来）；分块与词条见 [method describe_full]
static func describe(inst: ItemInstance, board: GridInventory = null) -> String:
	return String(describe_full(inst, board)["text"])


## 170：行内图标（链到格位词条的包一层 url）
static func icon(id: String) -> String:
	var img := UiTheme.tip_icon(id, UiText.t(String(ICONS[id])) if ICONS.has(id) else "")
	if ICON_TERMS.has(id):
		return "[url=term:%s]%s[/url]" % [ICON_TERMS[id], img]
	return img


## 087 / 170：分块的文字 + 词条。返回
## `{"head": 名字 / 副行 / 说明, "body": 正文, "faith_title" / "faith": 257 的赐福小节（神名、两列加成）, "foot": 脚注左边（金币、秤砣）, "set": 套装名, "text": 三块连起来, "terms": {id: {"name", "text"}}}`。
## 词条在文字里是 `[url=term:<id>]` 包着的下划线词（[method Glossary.mark]），悬浮窗钉住后停上去按 id 查 `terms` 开子窗。
## 词条 = 固定词条（[Glossary.TERMS]）+ 这件道具会施加的 buff（说明按定义生成）+ 弹词条的标签
## 408（作者 12-12）：能吃的【血肉】写吃了给什么、带回卖多少、占几格（好处在前）；作者 12-23：一项一行、数值靠右。吃不了是空
static func flesh_lines(inst: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	if not flesh_probe.is_valid() or inst == null or inst.def == null:
		return out
	var got: Variant = flesh_probe.call(inst)
	if not got is Dictionary or (got as Dictionary).is_empty():
		return out
	for row: Array in got["eat"]:
		out.append(EffectRows.pair(UiText.t("tip.flesh_eat") % row[0] if out.is_empty() else "　　" + String(row[0]), String(row[1])))
	out.append(EffectRows.pair(UiText.t("tip.flesh_sell"), "%s %d" % [icon("coin"), int(got["sell"])]))
	out.append(EffectRows.pair(UiText.t("tip.flesh_takes"), UiText.t("tip.flesh_cells") % inst.def.cell_count()))
	return out


## 209：包的三个局内字段写成句子（不耗耐久 / 卖价 / 负重）；不是包或没写返回空
static func bag_field_lines(def: ItemDef) -> Array[String]:
	var out: Array[String] = []
	if def == null or not def.is_bag:
		return out
	if def.bag_wear_free:
		out.append(UiText.t("tip.bag_wear_free"))
	elif def.bag_wear_save_chance > 0.0:
		out.append(UiText.t("tip.bag_wear_save") % roundi(def.bag_wear_save_chance * 100.0))
	if def.bag_value_mult != 1.0:
		out.append(EffectRows.mark(UiText.t("tip.bag_value") % _pct_parts(def.bag_value_mult)))
	if def.bag_weight_mult != 1.0:
		out.append(EffectRows.pair(UiText.t("tip.bag_weight"), UiText.t("tip.bag_half") if is_equal_approx(def.bag_weight_mult, 0.5) else "×" + String.num(def.bag_weight_mult, 2)))
	if def.bag_entrust_uses > 0:
		out.append(UiText.t("tip.bag_entrust_uses") % def.bag_entrust_uses)     # P06-1 信使背囊
	if def.bag_new_place_every > 0:
		out.append(UiText.t("tip.bag_new_place") % (int(new_place_probe.call(def)) if new_place_probe.is_valid() else def.bag_new_place_every))     # PAGES-01
	if def.bag_sacrifice:
		out.append(UiText.t("tip.bag_sacrifice"))     # P06-2 牺牲匣：空匣也消耗，先写明
	if def.bag_homing:
		out.append(UiText.t("tip.bag_homing"))     # P06-2 旅人的旧背包
	return out


## ESCAPE-BAG-01：逃生袋的规则一行；摆在棋盘上时再写里面的东西值多少、现在够哪一档
static func escape_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if not EscapeBag.is_escape(inst):
		return out
	out.append(EscapeBag.tx("tip_rule") % EscapeBag.STEPS)
	if board is GridInventory and board.has_item(inst.uid) and (board as GridInventory).requires_bag:
		var value := 0
		for uid in (board as GridInventory).contents_of(inst.uid):
			value += EscapeBag.value_of(board.get_item(uid))
		var tier := 150 if value >= 150 else (80 if value >= 80 else (30 if value >= 30 else 0))
		out.append(EscapeBag.tx("tip_tier") % [value, EscapeBag.tx("tip_%d" % tier)])
	return out


static func _frame_cut(uid: int) -> int:
	return int((frame_probe.call() as Dictionary)["cuts"].get(uid, 0)) if frame_probe.is_valid() else 0


## BAG-HAUL-01：搬货器具的规则一行；摆在棋盘上时再写这件现在减了几（器具写一共减了几，材料写被哪件减了几）
static func haul_lines(inst: ItemInstance, board: ItemContainer) -> Array[String]:
	var out: Array[String] = []
	if inst == null or inst.def == null:
		return out
	var pack := board as GridInventory
	var laid := pack != null and pack.requires_bag and pack.has_item(inst.uid)
	var inside: Array = pack.contents_of(inst.uid) if laid and pack.acts_as_bag(inst.def) else []
	var given := 0     # 这件器具现在一共减了几
	var cuts := HaulRelief.cuts(board)
	for v: Dictionary in cuts.values():
		if int(v["by"]) == inst.uid:
			given += int(v["cut"])
	var h := inst.def.haul
	var cut := int(h.get("cut", 0))
	var count := maxi(1, int(h.get("count", 1)))
	match HaulRelief.kind_of(inst.def):
		HaulRelief.RACK:
			var tol := int(h.get("tolerance", 0))
			var side := UiText.t("tip.haul_even") if tol == 0 else UiText.t("tip.haul_within") % tol
			out.append(TipTone.tell(UiText.t("tip.haul_rack") % [side, count, cut], not laid or given > 0))
		HaulRelief.STRAP:
			out.append(TipTone.tell(UiText.t("tip.haul_strap") % [count, cut], not laid or given > 0))
		HaulRelief.RETURN:
			var loaded := not laid or not inside.is_empty()
			var backs := int(back_probe.call()) if back_probe.is_valid() and board is GridInventory and (board as GridInventory).acts_as_bag(inst.def) and board.has_item(inst.uid) else -1
			out.append(TipTone.tell(UiText.t("tip.haul_return"), loaded))
			if int(h.get("free", 0)) > 0:
				out.append(TipTone.tell(UiText.t("tip.haul_backs") % int(h["free"]), loaded and backs != 0))
			if backs >= 0:
				out.append(TipTone.state(UiText.t("tip.haul_backs_left") % backs, backs > 0))
		HaulRelief.ESCORT:
			var guarded := HaulRelief.escorted(pack).filter(func(it: ItemInstance) -> bool: return pack.bag_of(it.uid) == inst.uid) if laid else []
			out.append(TipTone.tell(UiText.t("tip.haul_escort"), not laid or not inside.is_empty()))
			out.append(TipTone.tell(UiText.t("tip.haul_escort_road"), not laid or not guarded.is_empty()))
			if not guarded.is_empty():
				out.append(TipTone.state(UiText.t("tip.haul_escort_now") % Names.of_item(guarded[0]), true))
			elif not inside.is_empty():
				out.append(TipTone.state(UiText.t("tip.haul_escort_none"), false))
	if board == null or not board.has_item(inst.uid):
		return out
	var part := BoardStack.shown(board as GridInventory, inst.uid)
	if part.x < part.y:     # STACK-01
		out.append("[color=@dim]%s[/color]" % UiText.t("stack.under") % [part.x, part.y])
	var frame: Dictionary = frame_probe.call() if frame_probe.is_valid() else {}
	if int(frame.get("total", 0)) > 0 and int(frame["bag"]) == inst.uid:
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.frame_given") % int(frame["total"])))
	elif frame.get("cuts", {}).has(inst.uid):
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.frame_cut") % int(frame["cuts"][inst.uid])))
	if HaulRelief.held(board as GridInventory, inst):
		out.append("[color=@dim]%s[/color]" % UiText.t("tip.haul_held"))
	if OddBags.hung(board, inst):     # BAG-PACK-04
		out.append("[color=@dim]%s[/color]" % UiText.t("tip.odd_well_loose" if OddBags.loose(board).has(inst) else "tip.odd_well_hung"))
	if BagTune.kind_of(inst) == BagTune.BALLAST:     # TECH-TUNE-01
		out.append(TipTone.state(BagFoldBox.ballast_text(pack, inst), given > 0 or bool(BagTune.ballast_of(pack, inst).get("spare", false))))
	elif BagTune.kind_of(inst) == BagTune.LINING:
		var on := BagTune.lined_item(board as GridInventory, inst)
		out.append(TipTone.tell(UiText.t("tune.tip_lined") % Names.of_item(on) if on != null else UiText.t("tune.empty"), on != null))
	elif given > 0:
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.haul_given") % given))
	var grid := board as GridInventory
	if grid != null and grid.bags_touching(inst.uid).size() > 1 and grid.bag_of(inst.uid) != GridInventory.EMPTY_UID:     # 跨着几只包：算哪只的
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.across") % Names.of_item(grid.get_item(grid.bag_of(inst.uid)))))
	if inst.def.has_meta(BagTune.META):
		out.append("[color=@grant]%s[/color]" % UiText.t("tune.tip_item"))
	if cuts.has(inst.uid):
		var by := board.get_item(int(cuts[inst.uid]["by"]))
		out.append("[color=@grant]%s[/color]" % (UiText.t("tip.haul_cut") % [Names.of_item(by) if by != null else "", int(cuts[inst.uid]["cut"])]))
	return out


## 410：包的战斗效果写成一行「包里的武器：耗耐力 -20%」（[member ItemDef.bag_target_tags] 空 =「包里每件东西：」）；没有效果返回空
static func bag_effect_line(def: ItemDef) -> String:
	if def == null or not def.is_bag:
		return ""
	var parts: Array[String] = []
	for m in def.bag_mods:
		parts.append(Glossary.mod_text(m))
	if def.bag_amount_mult != 1.0:
		parts.append(UiText.t("tip.bag_amount") % _pct_parts(def.bag_amount_mult))
	if def.bag_give_mult != 1.0:
		parts.append(UiText.t("tip.bag_give") % _pct_parts(def.bag_give_mult))
	if def.bag_extra_uses > 0:
		parts.append(UiText.t("tip.bag_extra_uses") % def.bag_extra_uses)
	if parts.is_empty():
		return ""
	var what := UiText.t("tip.clause_sep").join(parts)
	if def.bag_target_tags.is_empty():
		return UiText.t("tip.bag_contents") % what
	return UiText.t("tip.bag_target") % [UiText.t("tip.and_sep").join(_names(def.bag_target_tags)), what]


## STAR-ELEM-01：这件在星轨上算哪一种（一颗星 + 元素的图标，不写字）；没带能读星轨的盘、不会读、或者不算 = 空
static func star_line(inst: ItemInstance, board: GridInventory) -> String:
	if star_probe.is_valid():
		board = star_probe.call() as GridInventory
	if not StarItems.carried(board):
		return ""
	var letter := StarItems.letter_of(inst.def, inst.rotation)
	if letter == "":
		return ""
	return "[color=#%s]★[/color] %s" % [UiPalette.star_color(letter).to_html(false), star_icon(letter, ELEMENT_ICON_SIZE)]


static func star_texture(letter: String) -> Texture2D:
	return load(TagRegistry.icon_path(StringName(String(STAR_ICONS[letter])))) as Texture2D


static func star_icon(letter: String, side: int, dim: bool = false) -> String:
	return "[img width=%d%s]%s[/img]" % [side, " color=#ffffff59" if dim else "", TagRegistry.icon_path(StringName(String(STAR_ICONS[letter])))]


## STAR-READ-01：停在星轨仪、经尺上 —— 已经成的写效果，差一枚的画次序（缺的那枚是空心星），别的次序压暗
static func star_page(inst: ItemInstance) -> Array[String]:
	var out: Array[String] = []
	if inst == null or not StarItems.READERS.has(inst.def.id) or not star_page_probe.is_valid():
		return out
	var page: Array = star_page_probe.call()
	if page.is_empty():
		return out
	for row: Dictionary in page[0]:
		out.append("%s 【%s】" % [star_order(row["id"]), row["name"]])
		if row["text"] != "":
			out.append("[color=@grant]%s[/color]" % row["text"])
	for row: Dictionary in page[1]:
		out.append(star_order(row["id"], row["at"]))
	var by_length := {}
	for id: String in page[2]:
		(by_length.get_or_add(id.length(), []) as Array).append(star_order(id, -1, true))
	for n: int in by_length:
		var rows: Array = by_length[n]
		for from in range(0, rows.size(), STAR_ROW[n]):
			out.append("   ".join(rows.slice(from, from + STAR_ROW[n])))
	return out


## 一条次序画成一排元素图标；[param miss] = 缺的是第几枚，画空心星
static func star_order(id: String, miss: int = -1, dim: bool = false) -> String:
	var out := ""
	for i in id.length():
		out += "[color=#%s]☆[/color]" % UiPalette.star_color(id[i]).to_html(false) if i == miss else star_icon(id[i], TAG_ICON_SIZE, dim)
	return out


## 410：倍率写成「+25」这两段（符号、百分数）
static func _pct_parts(mult: float) -> Array:
	return ["+" if mult > 1.0 else "", roundi((mult - 1.0) * 100.0)]


## 419：大地之神【天地】的分层在副行末尾写成「图形 + 字」（字是关键词，停上去出解释），[param role] 空 = 不写。
## 图在 `assets/ui/earth/<role>.png`，色是 [constant EarthHeaven.ROLE_COLORS]
const ROLE_ICON := "res://assets/ui/earth/%s.png"
const ROLE_ICON_SIZE := 18


static func role_chip(role: StringName) -> String:
	var color: Color = EarthHeaven.ROLE_COLORS.get(role, Color.WHITE)
	if role == EarthHeaven.STONE:
		color = color.lightened(0.45)     # 深石色在深底上看不清
	return "[img=%d]%s[/img][url=term:earth_%s][color=#%s][b]%s[/b][/color][/url]" % [ROLE_ICON_SIZE, ROLE_ICON % role, role, color.to_html(false), UiText.t("tip.role_%s" % role)]


static func describe_full(inst: ItemInstance, board: GridInventory = null, role: StringName = &"", stone_line: String = "", note: String = "") -> Dictionary:
	if inst == null or inst.def == null:
		return {"head": "", "body": "", "foot": "", "set": "", "text": "", "terms": {}}
	var def := inst.def
	var rarity := inst.rarity()     # 246 补充二：碎了的魔晶石低两档
	var rarity_style := "@%s%d" % [TextTemplate.RARITY_STYLE, clampi(rarity, 0, RARITY_NAMES.size() - 1)]
	# --- 头：名字（粗体、稀有度色）/ 副行（稀有度名 · 标签，按大类排，171）
	# 170 定稿：只有名字和稀有度名描边；标签、说明、正文、脚注里带色的字都不描（作者对比过后定的）
	var name_line := UiTheme.outline("[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [NAME_SIZE, rarity_style, Names.of_item(inst)])
	if inst.quality() > 0:     # 279 补充二：品质一档一枚金菱（作者 11-05 选 A），不写字
		name_line += " " + quality_marks(inst.quality())
	# 250（作者定）：类别 → 属性 → 本源 → 归属，每轴最多列一个（按道具里写的先后取第一个），内部标签不列（107 后续）
	var listed: Array = TagRegistry.first_per_category(def.tags)
	# 作者 12-05：稀有度不写字（边框和名字颜色已经说明），副行只剩标签和状态
	var extras: Array[String] = []
	if inst != null and inst.is_locked_by_player() and not inst.is_stone():     # 419：基石不写「已锁定」，写「基石」字样
		extras.append(UiText.t("prep.tag") % PrepList.label_of(inst) if inst.is_prepped() else UiText.t("tip.locked"))     # 230：副行末尾「已锁定」
	if role != &"":
		extras.append(role_chip(role))     # 419
	if inst != null and inst.is_stone():
		extras.append(role_chip(EarthHeaven.STONE))
	var rank_line := "[font_size=%d]%s[/font_size]" % [SUB_SIZE, UiTheme.outline("  ".join(extras))] if not extras.is_empty() else ""
	var tags_line := "[font_size=%d]%s[/font_size]" % [SUB_SIZE, tag_icons(listed)] if not listed.is_empty() else ""
	var metadata_line := "  ".join([tags_line, rank_line].filter(func(x: String) -> bool: return not x.is_empty()))
	var text_tags := listed.filter(func(t): return TagRegistry.icon_path(StringName(String(t))) == "")
	var desc := Names.description_of(def)     # 104：说明里的 {字段} 按这件道具自己的字段填
	# --- 正文
	var lines: Array[String] = []
	if def.is_bag:
		var size := def.shape.size_rotated(0) if def.shape != null else Vector2i.ZERO
		lines.append(UiText.t("tip.bag_size") % [size.x, size.y] + (UiText.t("tip.bag_only") % UiText.t("tip.list_sep").join(_names(def.bag_accept_tags)) if not def.bag_accept_tags.is_empty() else ""))
		var fx := bag_effect_line(def)
		if fx != "":
			lines.append(EffectRows.mark(TipTone.tell(fx, _bag_hits(inst, board))))
		for s in bag_field_lines(def):
			lines.append(UiText.t("tip.gap") + s)
	for row: Array in (hand_probe.call(inst) if hand_probe.is_valid() else HandOver.rows(inst)):
		lines.append(EffectRows.pair(row[0], row[1]))
	lines.append_array(haul_lines(inst, board).map(EffectRows.mark))     # BAG-HAUL-01
	lines.append_array(escape_lines(inst, board).map(EffectRows.mark))     # ESCAPE-BAG-01
	lines.append_array(flesh_lines(inst))
	var broke := RuleBreakers.tip_lines(inst, board)     # UNIQUE-01
	if not broke.is_empty() and RuleBreakers.ON_WEAPONS.has(def.id):
		broke[0] = icon("grant") + TipTone.state(broke[0], not TipTone.is_dark(broke[0]))
	lines.append_array(broke)
	if inst.def.id == CountdownModule.SPARE_HOUR:
		lines.append(UiText.t("tip.spare_hour") % CountdownModule.SPARE_CLOCK)     # HOUR-BOSS-03
	lines.append_array(Gloves.rule_lines(inst, board).map(func(s: String) -> String: return icon("grant") + s))     # GLOVE-01；麻绳手套的在下面增益句里
	lines.append_array(TwoInOne.tip_lines(inst, board))     # FUSE-01
	lines.append_array(Outfits.tip_lines(inst, board))     # SET-01
	lines.append_array(BorrowedUmbrella.tip_lines(inst))     # CHAIN-03
	lines.append_array(LaterEvents.tip_lines(inst))     # LATER-01
	lines.append_array(Boots.tip_lines(inst, board, boots_probe.call(inst) if boots_probe.is_valid() and Boots.is_boots(def) else {}))
	lines.append_array(OldCharm.tip_lines(inst, board))     # CHARM-ID-01
	lines.append_array(ItemChange.tip_lines(inst, board))     # TRANSFORM-01
	lines.append_array(Cursed.tip_lines(inst, board))     # CURSE-01
	lines.append_array(GardenerCards.tip_lines(inst, board))     # GARDENER-03
	var kit_line := String(kit_probe.call(inst)) if kit_probe.is_valid() else ""
	var kit_on := not TipTone.is_dark(kit_line)     # 器具的规则跟着它现在能不能用走
	if FieldBags.kind_of(inst.def) != "":
		lines.append(EffectRows.mark(TipTone.tell(FieldBags.rule_line(inst.def), kit_on)))     # BAG-FIELD-01
	if PackBags.kind_of(inst.def) != "":
		lines.append(EffectRows.mark(TipTone.tell(PackBags.rule_line(inst.def), kit_on)))     # BAG-PACK-02
	if TradeKits.kind_of(inst.def) != "":
		lines.append(EffectRows.mark(TipTone.tell(TradeKits.rule_line(inst.def), kit_on)))     # KIT-03
	if TradeKits.grafted(inst):
		lines.append(EffectRows.mark(UiText.t("trade.grafted") % TradeKits.GRAFT_CUT))
	lines.append_array(PackRules.tip_lines(inst, board).map(EffectRows.mark))     # BAG-PACK-01
	if stone_line != "":     # 419（作者 11-30）：基石给的那份加成写在正文第一行，基石的颜色
		lines.append("[color=#%s]%s[/color]" % [EarthHeaven.ROLE_COLORS[EarthHeaven.STONE].lightened(0.45).to_html(false), stone_line])
	if inst.state.has("dish"):     # GARDENER-02：野炊料理
		var dish: Dictionary = inst.state["dish"]
		lines.append_array(GardenerCook.lines(dish).map(EffectRows.mark))
		lines.append(UiText.t("garden.dish_steps") % int(dish["steps"]))
	if def.stands_for != &"":     # NIGHT-01
		lines.append(EffectRows.mark(UiText.t("tip.stands_for_%s" % def.stands_for)))
	if note != "":     # 报告 428 第 3 条：容器里「拾取后可与 X 合成」
		lines.append("[color=@dim]%s[/color]" % note)
	if kit_line != "":
		lines.append(kit_line)
	if hundred_probe.is_valid() and inst != null:
		var arm_line := String(hundred_probe.call(inst))
		if arm_line != "":
			lines.append(arm_line)
	for ab in def.keepsake_abilities:     # 信物代表的能力（望远镜 → 节点浮窗）：说明留给作者，能力写成生成行
		if UiText.TEXT.has("tip.ability_%s" % ab):
			lines.append(UiText.t("tip.ability_%s" % ab))
	# 212：魔兽 / 机关棋盘上的道具写它持有时的那一面（wild）：没有邻接、信仰、`applies`
	var wild := is_wild_on(inst, board)
	var profile := BattleCompiler.profile_of(def, wild)
	if wild:
		lines.append(UiText.t("tip.wild"))
	var spec := spec_for(inst, board)
	var compiled: CompiledItem = spec.item_of(inst.uid) if spec != null else null
	if compiled == null and spec != null and not spec.items.is_empty() and (board == null or not board.has_item(inst.uid) or Cursed.quiet(board, inst)):
		compiled = spec.items[0]     # 单独编的那块棋盘上只有它的副本
	var use_stats: StatSet = spec.stats_with_opening(compiled) if compiled != null else null
	var weapon := def.tags.has(&"weapon") or wild     # 212：魔兽身上的器官就是它的武器
	# 175 补 5.4：道具自己的「造成伤害后施加」（[member ItemDef.applies]）并进武器句写成一句两段；没有武器句才单写一行
	var own_gives := applies_phrases(def.wild_applies if wild else def.applies)
	var gives_used := false
	var fight_values := {}
	var fight_rule_index := -1
	var split_lines := {}     # 正文第几行 → 固定后换成的那一行（带拆分）
	var fight: Array = []     # 417：「战斗」小节的行（[左, 右]）
	# 作者 12-11：「下锅」小节只在食堂（食材仓库 / 锅）里直接显示，那里也不写「可食用」；别处固定悬浮窗后才展开
	var in_canteen := board != null and (board.id == Canteen.STORE_ID or board.id == Canteen.POT_ID)
	var edible := FoodModule.is_edible(def) and not wild
	if edible and not in_canteen:     # 458 + 作者 12-11：能直接吃的只写一行「可食用：A，B 持续N步」
		lines.append(eat_line(def))
	# 087（作者定）：没有「主武器」—— 包里每一件武器都各自出手，这里每件都按自己的规则写
	if profile != null:
		var own := StatSet.new()     # 279 补充二：自带属性按品质算完再写（品质 0 = 定义原值）
		profile.seed_stats(own)
		BattleCompiler.quality_stats(own, profile, inst.quality_power())
		var crit_base := BattleStats.default_base(BattleStats.CRIT_DAMAGE)
		var explicit_crit := profile.base_stats.has(BattleStats.CRIT_DAMAGE)
		if explicit_crit:
			crit_base = own.ensure(BattleStats.CRIT_DAMAGE).base
		var crit_total := use_stats.total_of(BattleStats.CRIT_DAMAGE, crit_base) if use_stats != null else crit_base
		if explicit_crit or (weapon and crit_total != crit_base):
			fight_values["crit"] = StatMath.to_float(crit_total) * 100.0
		for key in profile.base_stats:
			if weapon and String(key) == "damage":
				continue     # 170：武器的伤害写在武器句里
			var v := StatMath.to_float(own.ensure(StringName(String(key))).base)
			if key == BattleStats.CRIT_DAMAGE:
				continue
			if weapon and key == BattleStats.CRIT_CHANCE:
				fight_values["crit_chance"] = v * 100.0     # 武器自带的暴击率和暴击伤害一起进「战斗」表
				continue
			if edible:
				continue     # 作者 12-11：食物的属性已经写进「可食用」那一行（带着不给）
			# 作者 12-24：格挡、护甲和武器伤害一样写总值（词条、邻居给的都算上），固定后拆成「原值 +多出来的」
			var stat_name := Glossary.stat_name(StringName(String(key)))
			var total := v
			if ItemAffixes.STATS.has(StringName(String(key))) and compiled != null and not wild:
				total = StatMath.to_float(use_stats.total_of(StringName(String(key)), own.ensure(StringName(String(key))).base))
			var topped := _topped(inst, board, spec, StringName(String(key)))
			lines.append(TipTone.tell(EffectRows.pair(stat_name, base_stat_text(StringName(String(key)), total)), not topped))
			var split := _split_value(total, v)
			if split != "":
				split_lines[lines.size() - 1] = TipTone.tell(EffectRows.pair(stat_name, base_stat_text(StringName(String(key)), total)) + split, not topped)
		if not is_equal_approx(profile.power_mult, 1.0) and not weapon:
			lines.append(EffectRows.pair(UiText.t("tip.power"), "×%s" % str(profile.power_mult)))     # 273：说明留给作者，威力系数写成生成行（417：武器的进「战斗」小节）
		# 279 补充二：有品质的件，句子读编译副本里改过数的那几条（编译时第 6 步按定义的先后放在最前面）
		var own_rules: Array = profile.rules
		if compiled != null and (inst.quality_power() > 0 or AffixKinds.moves_cost(inst)) and compiled.rules.size() >= profile.rules.size():
			own_rules = compiled.rules.slice(0, profile.rules.size())
		for r in own_rules:
			var rule := r as AbilityRule
			if rule == null or (Makeshift.is_product(inst) and not weapon):
				continue     # SCAV-MAKE-01：拼出来的盾、甲、配件按三个位置写（[method Makeshift.tip_lines]），不再写一遍规则
			if weapon and fight.is_empty():     # 417（作者 11-28 选 B）：第一条自己出手的规则写成「战斗」小节，不再写武器句
				var crystals: Array[Dictionary] = []     # 写成三目会丢掉元素类型：不参战的武器（展示柜里的、换下来的）没有编译结果，提示就整块空了
				if compiled != null:
					crystals = compiled.loaded
				var fs := fight_stats(rule, use_stats, crystals, power_of(profile, compiled), [] as Array if gives_used else (def.wild_applies if wild else def.applies))
				if not fs.is_empty():
					fight_rule_index = own_rules.find(rule)
					fight_values.merge(fs)
					fight = fight_rows(fight_values)
					if not own_gives.is_empty():
						gives_used = true
					if rule.cadence is CycleCadence and (compiled == null or compiled.loaded.is_empty()):
						lines.append(slot_marks(def) + cycle_slots(def, rule, use_stats))     # 417：空槽画成一排空孔
					for extra_line in fs["lines"]:
						lines.append(String(extra_line))
					continue
			var sentence := ""
			if weapon and rule.cadence is CycleCadence:
				sentence = cycle_sentence(rule, use_stats, compiled.loaded if compiled != null else [] as Array[Dictionary], power_of(profile, compiled))     # 175：法杖轮读；273 乘威力系数
			elif weapon:
				sentence = weapon_sentence(rule, use_stats, [] as Array[String] if gives_used else own_gives)
				if sentence != "" and not own_gives.is_empty():
					gives_used = true
			if sentence != "":
				lines.append(sentence)
				if rule.cadence is CycleCadence and (compiled == null or compiled.loaded.is_empty()):
					lines.append(cycle_slots(def, rule, use_stats))
				continue
			var opening := opening_strikes(rule)
			if weapon and opening > 0:
				lines.append(UiText.t("tip.opening") % opening)     # 279：开局免费出手
				continue
			var line := Glossary.rule_text(with_damage_numbers(rule, use_stats), true)     # 142：耐力下面单写
			if weapon and not fight_values.is_empty() and _fires_itself(rule):     # 作者 12-24：武器自己出手给的状态进「战斗」；别的句子也不写 [出手时]
				var gives := _given_only(rule)
				if not gives.is_empty():
					var all: Array = (fight_values.get("gives", []) as Array) + gives
					fight_values["gives"] = all
					fight = fight_rows(fight_values)
					continue
				line = line.trim_prefix("[%s] " % UiText.t("trig.self_fired"))
				if UiText.lang != "zh":
					line = line.left(1).to_upper() + line.substr(1)
			var st := _stamina_of(rule, use_stats)
			if st > 0.0:
				line += UiText.t("tip.costs_stamina") % _num(st)
			lines.append(EffectRows.mark(line) if EffectRows.rule_splits(rule) else EffectRows.mark_tail(line))
		if fight.is_empty() and (fight_values.has("crit") or fight_values.has("crit_chance")):
			fight = fight_rows(fight_values)
	# 108（作者定）：别人挂到我身上的规则（邻居的增益规则、信仰附魔、晶石的供给）—— 只在棋盘上才有，来源名放句尾
	var attached_buffs := {}
	var enchant := "" if wild or def.is_token() else Forge.sentence(Forge.enchant_of(inst))
	var loaded := {}     # 171 §4：装进来的晶石已经有自己的装载行，它挂的供给规则不再另写一行「附加」
	if spec != null and board != null:
		for c in spec.loads:
			var crystal: ItemInstance = board.get_item(int(c)) if int(spec.loads[c]) == inst.uid else null
			if crystal != null:
				loaded[crystal.def.id] = true
	if compiled != null:
		for a in compiled.attached:
			var idx := int(a["rule_index"])
			if idx < 0 or idx >= compiled.rules.size():
				continue
			var ar := compiled.rules[idx] as AbilityRule
			Glossary.buffs_in_rules([ar], attached_buffs)
			if StringName(String(a["origin"])) == Forge.ORIGIN:     # 175 第三批：附魔单写一行
				enchant = AdjacencyText.rule_phrase(ar)
				continue
			if StringName(String(a["origin"])) == ElementApply.ORIGIN:     # 175 补充五：自己的「造成伤害后施加」；补 5.4：已并进武器句就不再写
				if not gives_used:
					lines.append(EffectRows.mark(applies_line(ar)))
				continue
			if loaded.has(StringName(String(a["origin"]))):
				continue
			lines.append("[color=@grant]%s[/color]" % (UiText.t("tip.attached") % [AdjacencyText.rule_phrase(ar), origin_name(StringName(String(a["origin"])), board)]))
	# 171 §4：装载槽 —— 装了几颗晶石写几行（空槽不写；同一颗占两个槽一行）
	lines.append_array(load_lines(inst, board, spec, use_stats))
	# P04：构筑三层里的孤王行囊、大地守护 —— 短提示写条件和差值，详情固定后展开；词条另成一栏（[AffixTip]）
	var build_rows: Array[Dictionary] = []
	if not wild:
		build_rows = BuildTip.rows(inst, board, _fighters_in(spec, board), _faith_id_of(board))
	var affix_rows := build_rows.filter(func(r: Dictionary) -> bool: return r.has("affix"))
	build_rows = build_rows.filter(func(r: Dictionary) -> bool: return not r.has("affix"))
	lines.append_array(BuildTip.short_lines(build_rows))
	var reacts := reactions_line(spec, compiled)     # 175：可引发的反应（按棋盘上别的道具带的元素）
	if reacts != "":
		lines.append(reacts)
	if def.is_token():     # 175 第三批：铸牌 —— 那一句附魔、怎么用
		var tok := Forge.enchant_of(inst)
		var said := Forge.sentence(tok)
		lines.append(icon("enchant") + TipTone.state(said if said != "" else UiText.t("tip.token_lost"), said != ""))
		lines.append(TipTone.tell(UiText.t("tip.token_use"), said != ""))
	for e in def.effects:
		var d: String = e.describe() if e != null and e.has_method("describe") else ""
		lines.append(UiText.t("tip.effect") % (d if d != "" else _type_name(e)))
	var recipes := ""
	var source := ""
	if not wild:     # 298：贴着谁能拼成什么（拼接配方两边都写，材料那边也写）
		recipes = fusions_line(def)
		source = made_from_line(def)
	if def.wear != null:     # 148：耐久 —— 剩几次、用完就碎
		lines.append(EffectRows.mark(wear_line(inst)))
	if ItemErosion.count(inst) > 0:     # 320 A9：侵蚀层数 —— 坏消息放后面
		lines.append("[color=#%s]%s[/color]" % [DANGER_HEX, ItemErosion.line(inst)])
		lines.append(UiText.t("erosion.item_help"))
	if def.needs_clear_above and not wild:     # MAP04-D 矿灯：头顶留空才亮，熄着写出来
		var on := ClearAbove.lit(board, inst)
		lines.append("[color=@%s]%s%s[/color]" % ["grant" if on else "dim", UiText.t("tip.clear_above"), "" if on else UiText.t("tip.clear_above_off")])
	if def.needs_fuel_above and not wild:     # MAP05-E 手炉：头顶有燃料才热
		var hot := Fuel.hot(board, inst)
		lines.append("[color=@%s]%s%s[/color]" % ["grant" if hot else "dim", UiText.t("tip.fuel_above"), "" if hot else UiText.t("tip.fuel_above_off")])
	if def.slide_hold != &"" and not wild:     # MAP07-E 油缆、货网、系缆棒
		lines.append("[color=@grant]%s[/color]" % UiText.t("tip.slide_" + String(def.slide_hold)))
	if def.slide_damage > 0.0 and not wild:
		lines.append("[color=@grant]%s[/color]" % (UiText.t("tip.slide_damage") % [roundi(def.slide_damage), roundi(def.slide_damage_max)]))
	var toss := FlaskToss.tip_line(inst, board as GridInventory) if not wild else ""     # FLASK-01
	if toss != "":
		lines.append(toss)
	lines.append_array(Charms.tip_lines(inst, board as GridInventory if not wild else null))     # CHARM-01
	if def.has_tag(Instruments.TAG):     # INSTR-01
		lines.append("[color=@grant]%s[/color]" % (UiText.t("tip.ring_pair") % TextTemplate.num(Instruments.WINDOW_SEC)))
	if Brews.is_brew(def):     # BREW-01
		lines.append("[color=@grant]%s[/color]" % UiText.t("brew.drinks"))
	if def.id == RootModule.KNIFE:     # MAP06-E 修枝刀
		lines.append("[color=@grant]%s[/color]" % UiText.t("tip.pruning_knife"))
	if TrophyModule.is_trophy(def):     # TROPHY-01：搬着它的麻烦
		lines.append(TrophyModule.trouble_of(def.id))
	if Cargo.is_cargo(inst):     # CARGO-01
		lines.append(Cargo.temper_of(def.id))
		var shape := Cargo.state_text(def.id, Cargo.hurt_of(inst))
		if shape != "":
			lines.append("[color=@%s]%s[/color]" % ["grant" if Cargo.tier_of(def.id, Cargo.hurt_of(inst)) == 0 else "dim", shape])
	if LivingBand.held(inst):     # MAP06-E 活根环
		lines.append("[color=@grant]%s[/color]" % (UiText.t("tip.living_band") % [LivingBand.count(inst), LivingBand.MAX_CELLS]))
	for made in Makeshift.tip_lines(inst):     # SCAV-MAKE-01：三件投料各给了什么
		lines.append("[color=@grant]%s[/color]" % made)
	if Stagger.steps_of(inst) > 0 and not wild:     # STAGGER-01
		lines.append("[color=@grant]%s[/color]" % (UiText.t("stagger.tip") % Stagger.sec(Stagger.seconds_of(inst))))
	if WeaponFold.is_folded(def) and not wild:
		lines.append(UiText.t("half.tip"))
	if HandleShape.tip_line(inst) != "":     # 换柄下线前那一局里改过的
		lines.append("[color=@grant]%s[/color]" % HandleShape.tip_line(inst))
	if inst.is_benched() and not FoldedGoods.held(inst):     # 2026-10-22：标了不参战 —— 写清楚，不然读数掉下来不知道为什么
		lines.append("[color=#%s]%s[/color]" % [DIM_HEX, UiText.t("tip.staked" if inst.is_staked() else "tip.benched")])
	var kept := MarcusAward.keep_of(inst)     # MARCUS-03：论功行赏留在这件上的
	if kept > 0.0:
		lines.append("[color=@grant]%s[/color]" % (UiText.t("tip.merit_keep") % [Glossary.stat_name(MarcusAward.primary_of(def)), String.num(kept, 1).trim_suffix(".0")]))
	var honor := {}
	if def.growth != null and def.growth.runs_on_honor():
		honor = honor_card(inst)
		lines.append(honor.summary)
		var owed := MarcusAward.owed_names(inst)     # MARCUS-03：论功行赏还欠着哪几阶
		if owed != "":
			lines.append("[color=@dim]%s[/color]" % (UiText.t("tip.merit_owed") % owed))
	elif def.growth != null:
		var gst := faith_status()
		lines.append_array(growth_lines(inst, board, not gst.is_empty() and not faith_lit(def, gst)))
	var adj := GrowthProfile.adjacency_of(inst)     # 256：军功牌的增益跟着阶走
	if adj != null and not wild:
		var g := AdjacencyText.grant(adj)
		if g != "" and honor.is_empty() and not Makeshift.is_product(inst):
			lines.append(EffectRows.mark(icon("grant") + TipTone.state(g, _grant_hits(inst, board, adj))))
		var rv := AdjacencyText.receive(adj)
		if rv != "":
			lines.append(EffectRows.mark(icon("receive") + ("[color=@receive]%s[/color]" % rv if _receive_hits(inst, board, adj) else TipTone.dark(rv))))
		if adj.has_feed():     # 148：供给 —— 站在谁的装载槽上就给谁；171：晶石自己写装在哪
			var line := AdjacencyText.feed(adj)
			if inst.is_broken():
				lines.append(icon("load") + TipTone.dark(line + UiText.t("tip.broken_feed")))
			else:
				var fed := load_status_line(inst, board, spec)
				lines.append(EffectRows.mark(icon("load") + TipTone.state(line, not _live(inst, board) or not TipTone.is_dark(fed))))
				lines.append(fed)
	lines.append_array(Gloves.tip_lines(inst, board))     # GLOVE-01：戴在哪把上，写在效果后面
	if not wild:     # STAR-ELEM-01
		var star := star_line(inst, board)
		if star != "":
			lines.append(star)
		lines.append_array(star_page(inst))
	if not wild:     # GEAR-01：摆法条件 —— 在棋盘上、现在没满足的灰着
		for pb in def.placement_bonuses:
			if pb != null:
				var lit_ := board == null or not board.has_item(inst.uid) or pb.met(board, inst.uid)
				lines.append(EffectRows.mark("%s[color=@%s]%s[/color]" % [icon("receive"), "receive" if lit_ else "dim", pb.describe()]))
	if not wild:     # ARMOR-01
		for aura in def.weapon_auras:
			if aura != null:
				lines.append(icon("grant") + TipTone.state(aura.describe(board, inst.uid), _aura_hits(inst, board, aura, spec)))
	var status := faith_status() if def.has_faith() else {}
	var faith := "" if wild else faith_section(def, status)     # 257：赐福加成收成正文下面的一个小节（神名虚线分隔）
	if inst.is_pinned():     # 255（作者 11:00）：先说功效，「拿不下、丢不掉」只作最后一行小字
		lines.append("[font_size=%d][color=@tip_meta]%s[/color][/font_size]" % [FOOT_SIZE, UiText.t("tip.pinned" if inst.is_anchored() else "tip.pin_moves")])     # 256：可以挪的写「能挪、丢不掉」
	if inst.state.get(ItemInstance.ISSUED_KEY, "") == "event":     # ROLE-EVENT-01（作者 12-28）：事件里借来的，归还写在这里、不写在选项上
		lines.append("[font_size=%d][color=@tip_meta]%s[/color][/font_size]" % [FOOT_SIZE, UiText.t("tip.trip_loan")])
	# --- 脚注：金币、秤砣（170：不写格数），右边套装名
	var foot := "[font_size=%d][color=@tip_meta]%s[/color][/font_size]" % [FOOT_SIZE, UiText.t("tip.foot") % [icon("coin"), "？" if inst.state.has(OddShop.UNPRICED) else str(ItemValue.of_in(inst, board)), icon("weight"), maxi(0, GardenerCards.shown_weight(inst, board, weight_probe.call() if weight_probe.is_valid() else []) - _frame_cut(inst.uid))]]     # 129：重（256：操练打折后）
	var set_name := set_name_of(def.set_id)
	# --- 词条：这件道具会施加的 buff（id → 按定义生成的说明）+ 固定词条 + 弹词条的标签
	var extra := Glossary.tag_terms(text_tags)     # 096：登记了说明的标签也是词条（193 补充三：只剩没图、还写成字的那些）
	extra.merge(Glossary.faith_terms(def))     # 250：信仰的说明跟着归神的道具走（两个标签删了）
	var item_buffs := Glossary.buffs_in_item(def)
	item_buffs.merge(attached_buffs)     # 108：挂到我身上的规则施加的 buff（弓身上的【中毒】）也是词条
	if compiled != null:
		for e in compiled.loaded:     # 175 补 5.4：轮读法杖每颗晶石施加的元素状态也是词条
			var lb := ReactionResolver.mark_buff(StringName(String((e.get("applies", {}) as Dictionary).get("buff", ""))))
			if lb != null:
				item_buffs[lb.id] = lb
	for a in (def.wild_applies if wild else def.applies):
		if a != null and (a as ElementApply).buff != null:
			item_buffs[(a as ElementApply).buff.id] = (a as ElementApply).buff
	for id in item_buffs:
		var bd: BuffDef = item_buffs[id]
		if Names.of(bd) != "":
			extra[Names.of(bd)] = {"id": String(id), "text": Glossary.describe_buff(bd), "style": Glossary.status_style(bd)}
	var pot := "" if wild else canteen_line(def)     # 作者 11-27（71）：食材的「下锅」小节在正文开头
	if whole_off(inst, board):     # 整件不算：上面各写各的都压灰
		lines.assign(TipTone.tell_all(lines, false))
		for i in split_lines:
			split_lines[i] = TipTone.dark(split_lines[i])
		for row: Array in fight:
			for j in row.size():
				if row[j] is String:
					row[j] = TipTone.dark(String(row[j]))
		faith = TipTone.dark(faith) if faith != "" else ""
	# 455：负数用数学减号「−」，不用连字符（说明是作者写的，不动）
	pot = minus_sign(pot)
	faith = minus_sign(faith)
	for i in lines.size():
		lines[i] = minus_sign(lines[i])
	for row in fight:
		for j in (row as Array).size():
			if (row as Array)[j] is String:
				(row as Array)[j] = minus_sign(String((row as Array)[j]))
	# 词条栏（作者 12-24）：后来加在这一件上的 —— 词条、附魔、染色、冲孔（LINE-01）
	var affix := minus_sign(AffixTip.section(inst, affix_rows, enchant, LineMarks.tip_rows(inst)))
	if affix != "" and whole_off(inst, board):
		affix = TipTone.dark(affix)
	var fight_plain := ""
	for row in fight:
		fight_plain += String((row as Array)[0]) + " " + String((row as Array)[1]) + "\n"
	var rest := metadata_line + "\n" + fight_plain + pot + "\n" + "\n".join(lines) + "\n" + affix + "\n" + faith + "\n" + desc + "\n" + recipes + "\n" + source
	var found := Glossary.terms_in(rest, extra)
	var terms := {}
	for f in found:
		terms[String(f["id"])] = {"name": f["name"], "text": f["text"], "style": String(f.get("style", "term"))}
	terms.merge(tag_icon_terms(listed))
	if inst.is_stone():
		terms["earth_stone"] = {"name": UiText.t("tip.role_stone"), "text": UiText.t("tip.role_stone_text")}
	if role != &"":
		terms["earth_%s" % role] = {"name": UiText.t("tip.role_%s" % role), "text": UiText.t("tip.role_%s_text" % role)}
	for k in ICON_TERMS.values():     # 行首图标链到格位的词条
		if rest.contains("term:" + k):
			terms[k] = {"name": UiText.t(String(ICON_TERM_NAMES[k])), "text": Glossary.term_text(k)}
	var head := name_line + "\n" + Glossary.mark_rich(metadata_line, found)
	# 193：没有正文（战利品只有价值与重量）就是空串 —— 悬浮窗藏掉分隔线与正文，纯文字也不拼空行
	var body := _body_text(lines, desc, found)
	var pinned_body := ""
	if not split_lines.is_empty():
		for i in split_lines:
			lines[i] = minus_sign(split_lines[i])
		pinned_body = _body_text(lines, desc, found)
	var affix_title := "" if affix == "" else "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.affix_title")]
	if affix != "":
		affix = "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, _mark(affix, found)]
	var faith_title := "" if faith == "" else faith_title_of(def, status)
	if faith != "":
		faith = "[font_size=%d]%s[/font_size]" % [BODY_SIZE, _mark(faith, found)]
	var fight_bb := ""
	var fight_head := ""
	var pinned_fight := Callable()
	if not fight.is_empty():
		fight_head = fight_title()
		fight_bb = "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, _mark(Glossary.columns(fight, fight_widths()), found)]
	if not fight.is_empty() and board != null and board.has_item(inst.uid):
		pinned_fight = _pinned_fight.bind(inst, wild, fight_rule_index, fight_values, found, whole_off(inst, board))
	var pot_head := "" if pot == "" else pot_title()
	var pot_on_pin := pot != "" and not in_canteen     # 作者 12-11：食堂外「下锅」小节等固定悬浮窗后才展开
	if pot != "":
		pot = "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, Glossary.mark_rich(pot, found)]
	var recipe_title := ""
	if not recipes.is_empty():
		recipe_title = "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.fuses_to")]
	var headline := ""
	if fight_values.has("dps"):
		# 作者 12-05 选 A：右上大字跟伤害类型走 —— 元素用元素色，物理用中性亮字（物理色偏红，像负面读数）
		var dtype := String(fight_values.get("type", DamageTypes.PHYSICAL))
		var color := "@tip_fg" if dtype == String(DamageTypes.PHYSICAL) else "@%s%s" % [TextTemplate.DAMAGE_STYLE, dtype]
		headline = "[right][font_size=38]%s[/font_size]\n[font_size=%d][color=@tip_meta]%s[/color][/font_size][/right]" % [_fight_val(String.num(float(fight_values.dps), 1), "", TipTone.DIM if whole_off(inst, board) else color), SUB_SIZE - 2, UiText.t("tip.f_dps")]
	var text := head + ("\n" + headline if headline != "" else "") + "\n" + (String(honor.heading) + "\n" if not honor.is_empty() else "") + (fight_head + "\n" + fight_bb + "\n" if fight_bb != "" else "") + (pot_head + "\n" + pot + "\n" if pot != "" and not pot_on_pin else "") + (body + "\n" if body != "" else "") + (affix_title + "\n" + affix + "\n" if affix != "" else "") + (faith_title + "\n" + faith + "\n" if faith != "" else "") + (recipe_title + "\n" + recipes + "\n" if recipes != "" else "") + (source + "\n" if source != "" else "") + foot + (UiText.t("tip.set") % set_name if set_name != "" else "")
	return {"ground": preload("res://ui/inventory/tooltip_ground.gd").category(def), "rarity": rarity, "nameplate": name_line, "headline": headline, "rank_line": rank_line, "tags_line": Glossary.mark_rich(tags_line, found), "source": source, "head": head, "honor": honor, "fight_title": fight_head, "fight": fight_bb, "pinned_fight": pinned_fight, "pot_title": pot_head, "pot": pot, "pot_on_pin": pot_on_pin, "body": body, "pinned_body": pinned_body, "affix_title": affix_title, "affix": affix, "faith_title": faith_title, "faith": faith, "recipe_title": recipe_title, "recipes": recipes, "foot": foot, "set": set_name, "story_title": story_title(), "story": story_section(inst), "text": text, "terms": terms,
		"build_detail": "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, minus_sign(BuildTip.detail(build_rows))] if not build_rows.is_empty() else ""}


## 标关键词、伤害色；没生效的灰行里不再跳出别的颜色
static func _mark(text: String, found: Array) -> String:
	return TipTone.flatten(Glossary.mark_rich(text, found))


#region 现在算不算数（作者 2027-01-02：灰只表示没生效，见 [TipTone]）
## 放在背包里（或者在敌人的棋盘上）才说得上生效没生效；地上、商店、仓库里的不判
static func _live(inst: ItemInstance, board: GridInventory) -> bool:
	return inst != null and board != null and board.has_item(inst.uid) and (board.requires_bag or board.has_meta(EnemyKit.HIT_META))


## 整件都不算：不参战、展品（护送、悬挂着的也在 [method Showcase.shown] 里）、灯熄着、手炉凉着、瓶罐没指着武器、整件休眠又不留战斗那一面的
static func whole_off(inst: ItemInstance, board: GridInventory) -> bool:
	if not _live(inst, board) or is_wild_on(inst, board):
		return false
	var def := inst.def
	if inst.is_benched() or Showcase.shown(board, inst) or Cursed.quiet(board, inst) or not ClearAbove.lit(board, inst) or not Fuel.hot(board, inst):
		return true
	if FlaskToss.follows(def) and TipTone.is_dark(FlaskToss.tip_line(inst, board)):
		return true
	return def.growth == null and def.has_faith() and FaithState.is_inert(def, FaithState.board_tag(board)) and not FaithState.keeps_combat_when_dormant(def)


## 增益格上现在有没有收得到的（和编译同一套判断）
static func _grant_hits(inst: ItemInstance, board: GridInventory, adj: AdjacencyProfile) -> bool:
	if not _live(inst, board):
		return true
	if _asocial(inst, board):
		return false
	if BattleCompiler.picks_takers(inst.def):
		return not BattleCompiler.takers_of(board, inst).is_empty()
	var lit := BattleCompiler._lit_neighbors(board, inst, adj.grant_cells, adj.grant_filter, adj.grant_filter_all, &"?", true)
	return not lit.is_empty() and adj.grant_met(board, lit)


static func _receive_hits(inst: ItemInstance, board: GridInventory, adj: AdjacencyProfile) -> bool:
	if not _live(inst, board):
		return true
	return not _asocial(inst, board) and not BattleCompiler._lit_neighbors(board, inst, adj.receive_cells, adj.receive_filter, [] as Array[StringName], &"?", true).is_empty()


## 格挡、庇护只算最高的一件：被别的盖过去的那条不算。盾合起来挡的（马库斯）每面都算
static func _topped(inst: ItemInstance, board: GridInventory, spec: CombatantSpec, key: StringName) -> bool:
	if not key in [BattleStats.BLOCK, BattleStats.AEGIS] or spec == null or spec.block_rule.is_valid() or not _live(inst, board):
		return false
	var mine := spec.item_of(inst.uid)
	if mine == null:
		return false
	var v := mine.stats.total_of(key)
	return spec.items.any(func(it: CompiledItem) -> bool:
		var other := it.stats.total_of(key)
		return other > v or (other == v and it.source_uid < inst.uid))


## 整件休眠的不给也不收
static func _asocial(inst: ItemInstance, board: GridInventory) -> bool:
	return whole_off(inst, board) or FaithState.is_inert(inst.def, FaithState.board_tag(board))


static func _aura_hits(inst: ItemInstance, board: GridInventory, aura: WeaponAura, spec: CombatantSpec) -> bool:
	if not _live(inst, board) or spec == null:
		return true
	return aura.times(board, inst.uid) > 0 and spec.items.any(func(it: CompiledItem) -> bool: return aura.fits(it, inst.uid, board))


## 包的战斗效果现在有没有管着谁
static func _bag_hits(inst: ItemInstance, board: GridInventory) -> bool:
	if not _live(inst, board) or not board.acts_as_bag(inst.def):
		return true
	return board.contents_of(inst.uid).any(func(uid: int) -> bool: return BattleCompiler.bag_fx_of(board, uid) == inst.def and not whole_off(board.get_item(uid), board))
#endregion


## 正文：生成的行 + 作者写的说明（斜体）
static func _body_text(lines: Array[String], desc: String, found: Array) -> String:
	var parts: Array[String] = []
	if not lines.is_empty():
		parts.append("[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, _mark(EffectRows.layout(lines), found)])
	if desc != "":
		parts.append("[font_size=%d][i][color=@tip_desc]%s[/color][/i][/font_size]" % [DESC_SIZE, Glossary.mark_rich(desc, found)])
	return "\n".join(parts)


## 257：赐福小节 —— 每条加成一行两列（左：生效条件 `@faith`；右：加成 `@val`）（作者 2026-11-30 删了信物，信物脚注随之删掉）。
## 096 / 107：局里没生效的（不奉这位神）整行灰、不分色；局外照分色写。不归神或什么都没有返回空
static func faith_section(def: ItemDef, status: Dictionary) -> String:
	if def == null or not def.has_faith():
		return ""
	var rows: Array = []
	for fb in def.faith_bonuses:
		var b := fb as FaithBonus
		if b == null:
			continue
		if status.is_empty() or bonus_lit(def, b, status):
			rows.append([Glossary.faith(b.gate_text()), Glossary.val(b.effect_text().strip_edges())])
		else:
			rows.append(["[color=#%s]%s[/color]" % [DIM_HEX, b.gate_text()], "[color=#%s]%s[/color]" % [DIM_HEX, b.effect_text().strip_edges()]])
	if rows.is_empty():
		return ""
	# 两列放得下就左条件、右加成；放不下（长句、英文）就条件一行、加成另起一行靠左，不再右对齐折行、也不撑出窗
	var avail := Glossary.TIP_WIDTH - Glossary.COL_SLACK
	var fits := rows.all(func(r: Array) -> bool: return Glossary.est_width(String(r[0]), BODY_SIZE) + Glossary.est_width(String(r[1]), BODY_SIZE) <= avail)
	if fits:
		return Glossary.columns(rows, Glossary.two_widths(rows, BODY_SIZE))
	var out: Array[String] = []
	for r in rows:
		out.append(String(r[0]))
		out.append(EffectRows.mark(String(r[1])))     # 作者 12-23：能拆成「名称 数值」的拆成两列
	return EffectRows.layout(out)


## 257：赐福小节的标题 —— 神名（信力色；局里这件的神没激活就灰）
static func faith_title_of(def: ItemDef, status: Dictionary) -> String:
	var name := origin_name(def.faith_tag())
	return Glossary.faith(name) if status.is_empty() or faith_lit(def, status) else "[color=#%s]%s[/color]" % [DIM_HEX, name]


## 417（作者 11-28 选 B）：武器「战斗」小节的数 —— 第一条自己出手的规则（定时出手 / 法杖弓弩轮读）。
## 返回 `{"damage", "type", "true", "period", "stamina", "free", "power", "applies": [[BuffDef, 层]], "dps", "lines": 小节外还要写进正文的句子}`；
## 不是这种规则（不造成伤害、开局出手…）返回空，照旧写句子。
## 每秒伤害 = 伤害 ÷ 周期（就是上面两行的数，含暴击期望与棋盘上的加成）；法杖装了晶石 = 一轮各颗之和 ÷（颗间 × (颗数 − 1) + 一轮后歇）；
## 弓装着箭 = 各发平均 ÷ 周期。持续伤害（流血、灼伤…）不算 —— 所以叫「基础」
static func fight_stats(rule: AbilityRule, stats: StatSet, loaded: Array[Dictionary], mult: float, own_applies: Array) -> Dictionary:
	if rule == null:
		return {}
	var out := {"true": 0.0, "free": false, "power": mult, "gives": [] as Array[String], "lines": [] as Array[String], "damage": 0.0, "type": DamageTypes.PHYSICAL}
	var on_hit := applies_phrases(own_applies)     # 打中才给的
	var st := _stamina_of(rule, stats)
	if rule.cadence is CycleCadence:
		var p := (rule.cadence as CycleCadence).periods(stats)
		var b := _cycle_base(rule, stats)
		out["stamina"] = st
		out["free"] = rule.free_when_loaded and not loaded.is_empty()
		if loaded.is_empty():
			out["damage"] = _powered(float(b[0]), stats, 0.0, mult)
			out["type"] = b[1]
			out["period"] = p.y
			out["dps"] = float(out["damage"]) / maxf(0.01, p.y)
			if rule.free_when_loaded and st > 0.0:
				out["lines"].append(UiText.t("tip.f_free_hint"))
		else:
			# 装了：每颗那一下写在装载行（照旧），轮法写一句；小节里写耐力和每秒伤害
			var total := 0.0
			for e in loaded:
				total += _powered(float(b[0]), stats, StatMath.to_float(int(e.get("damage", 0))), mult * StatMath.to_float(ArrowTrick.rate_of(e))) * ArrowTrick.hits_of(e) + StatMath.to_float(int(e.get("true", 0)))
			var round_s := p.y if shoots_ammo(rule) or loaded.size() == 1 else p.x * float(loaded.size() - 1) + p.y
			var shots := 1.0 if shoots_ammo(rule) else float(loaded.size())
			out["dps"] = (total / float(loaded.size()) * shots) / maxf(0.01, round_s)
			out["damage"] = 0.0
			out["lines"].append(_cycle_head(rule, stats, loaded, mult))
		out["gives"] = on_hit
		return out
	if not (rule.cadence is CooldownCadence) or not (rule.trigger is OnSchedule):
		return {}
	var hz := rule.cadence.estimated_hz(stats) if stats != null else 1.0 / maxf(0.01, (rule.cadence as CooldownCadence).seconds)
	if hz <= 0.0:
		return {}
	var dmg := 0.0
	var pure := 0.0
	var type := DamageTypes.PHYSICAL
	for e in rule.effects:
		if e is DealDamage:
			dmg += (e as CombatEffect).estimated_damage(stats) if stats != null else (e as DealDamage).amount
			if (e as DealDamage).pure and (e as DealDamage).damage_stat == &"":
				pure += (e as DealDamage).amount
			if (e as DealDamage).damage_type != DamageTypes.PHYSICAL:
				type = (e as DealDamage).damage_type
	if dmg <= 0.0:
		return {}
	var strikes := strikes_of(rule)     # 双持：一次出手打几下
	# 作者 12-24：给自己的和给对手的状态都进「战斗」，写明谁、获得还是失去，不写 [出手时]；双持一次出手给几份就写几份的总数
	var applied := {}
	var totals := {}
	for e in rule.effects:
		var key := _given_key(e)
		if key != "":
			totals[key] = int(totals.get(key, 0)) + _given_stacks(e)
	var others: Array[String] = []
	for e in rule.effects:
		if e is ApplyStatus and (e as ApplyStatus).buff != null:
			applied[(e as ApplyStatus).buff.id] = true
		var key := _given_key(e)
		if key == "" or not totals.has(key):
			continue
		others.append(_given_phrase(e, int(totals[key])))
		totals.erase(key)
	var extras: Array[String] = []
	var buffs := {}
	Glossary.buffs_in_rules([rule], buffs)
	for id in buffs:
		if not applied.has(id):
			extras.append((buffs[id] as BuffDef).sentence_text())
	var period := 1.0 / hz
	out["damage"] = dmg
	out["strikes"] = maxi(1, strikes)
	out["type"] = type
	out["true"] = pure
	out["period"] = period
	out["stamina"] = st
	out["dps"] = dmg / maxf(0.01, period)
	for habit in WeaponHabits.lines(rule, stats):     # WEAPON-01
		out["lines"].append(EffectRows.mark(habit))
	var nth := _hit_note(rule)
	if nth != "":
		out["lines"].append(nth)
	others.append_array(on_hit)
	out["gives"] = others
	if not extras.is_empty():
		out["lines"].append(UiText.t("tip.f_with") % bracketed(extras))
	return out


## 417：空的装载 / 装填槽 —— 一个槽一枚灰的装载槽图标，后面空一格
static func slot_marks(def: ItemDef) -> String:
	var n := def.adjacency.load_cells.size() if def != null and def.adjacency != null else 0
	var img := UiTheme.tip_icon("load_off", "", 20)
	if n <= 0 or img == "":
		return ""
	return img.repeat(n) + " "


## 417：法杖 / 弓装了东西时正文那句轮法（不带耐力 —— 耐力在小节里）
static func _cycle_head(rule: AbilityRule, stats: StatSet, loaded: Array[Dictionary], mult: float) -> String:
	var p := (rule.cadence as CycleCadence).periods(stats)
	if loaded.size() == 1:
		return UiText.t("tip.cycle_one" + ("_ammo" if shoots_ammo(rule) else "")) % [_num(p.y, 1), cycle_shots(rule, stats, loaded, mult)[0]]
	if shoots_ammo(rule):
		return UiText.t("tip.cycle_many_ammo") % [loaded.size(), _num(p.y, 1)]
	return UiText.t("tip.cycle_many") % [loaded.size(), _num(p.x, 1), _num(p.y, 1)]


## 417：小节的行首（图标 + 名字）
static func _fight_key(icon_path: String, key: String) -> String:
	var img := ""
	if ResourceLoader.exists(icon_path):
		img = "[img=%s]%s[/img] " % ["20x20", icon_path]
	return img + UiText.t(key)


## 417：小节的右列（金色粗体数 + 小号单位）
static func _fight_val(num: String, unit: String = "", color: String = "@val") -> String:
	var v := "[b][color=%s]%s[/color][/b]" % [color, num]
	if unit != "":
		v += " [font_size=%d][color=@tip_meta]%s[/color][/font_size]" % [FOOT_SIZE, unit]
	return v


## 每秒伤害在标题区展示；固定时，战斗表另列发生变化的基础值与加成。
static func fight_rows(fs: Dictionary, base: Dictionary = {}) -> Array:
	var rows: Array = []
	var dcol := "@%s%s" % [TextTemplate.DAMAGE_STYLE, String(fs.get("type", DamageTypes.PHYSICAL))]
	var n := int(fs.get("strikes", 1))
	var bn := int(base.get("strikes", 1))
	if float(fs.get("damage", 0.0)) > 0.0:
		var hit := float(fs.damage) / n
		var hits := " × %d" % n if n >= 2 else ""
		# 元素伤害在数后注明类型（物理是默认，不写）：不能只靠颜色区分
		var dtype := StringName(fs.get("type", DamageTypes.PHYSICAL))
		var unit := "" if dtype == DamageTypes.PHYSICAL else Glossary.damage_type_name(dtype)
		rows.append([_fight_key(FIGHT_ICONS["damage"], "tip.f_damage"), _fight_val(_num(hit) + hits, unit, dcol) + _split_value(hit, float(base.get("damage", hit * bn)) / bn)])
		if float(fs["true"]) > 0.0:
			var pure := float(fs["true"]) / n
			rows.append(["　" + UiText.t("tip.f_true"), _fight_val(_num(pure), "", "@dmg_true") + _split_value(pure, float(base.get("true", pure * bn)) / bn)])
	if float(fs.get("period", 0.0)) > 0.0:
		var speed := 1.0 / float(fs.period)
		var base_period := float(base.get("period", fs.period))
		var base_speed := 1.0 / base_period if base_period > 0.0 else speed
		var value := _fight_val(_num(speed, 2))
		rows.append([_fight_key(FIGHT_ICONS["period"], "tip.attack_speed"), value + _split_value(speed, base_speed, 2)])
	var cost := 0.0 if fs.get("free", false) else float(fs.get("stamina", 0.0))
	if fs.get("free", false) or cost > 0.0 or float(base.get("stamina", 0.0)) > 0.0:
		var base_cost := 0.0 if base.get("free", false) else float(base.get("stamina", cost))
		var cost_text := _fight_val(UiText.t("tip.f_free")) if fs.get("free", false) else _fight_val(_num(cost), UiText.t("tip.f_each"))
		rows.append([_fight_key(FIGHT_ICONS["stamina"], "tip.f_stamina"), cost_text + _split_value(cost, base_cost)])
	var power := float(fs.get("power", 1.0))
	if not is_equal_approx(power, 1.0) or not is_equal_approx(float(base.get("power", power)), power):
		rows.append([_fight_key(FIGHT_ICONS["power"], "tip.power"), _fight_val("×" + _num(power, 2)) + _split_value(power, float(base.get("power", power)), 2)])
	for one in fs.get("gives", []):
		var said := String(one).left(1).to_upper() + String(one).substr(1)     # 英文行首大写
		var cut := said.rfind("×")
		if cut < 0 or not said.substr(cut + 1).is_valid_int():     # 没有层数、后面还有补充的整句写
			rows.append([EffectRows.with_icons(said), ""])
			continue
		rows.append([EffectRows.with_icons(said.left(cut).strip_edges(false, true)), _fight_val(said.substr(cut))])
	if fs.has("crit_chance"):
		rows.append([_fight_key("res://assets/ui/effects/axis_crit_chance_pos.png", "axis.what_crit_chance"), _fight_val(_num(float(fs.crit_chance)) + "%")])
	if fs.has("crit"):
		var crit := float(fs.crit)
		rows.append([_fight_key("res://assets/ui/effects/axis_crit_damage_pos.png", "axis.what_crit_damage"), _fight_val(_num(crit) + "%") + _split_value(crit, float(base.get("crit", crit)), 1, "%")])
	# 作者 12-05 选 A：每秒伤害只在右上角写一次，战斗表里不再重复
	return rows


## 两端都按面板精度取整，再计算显示差额。
static func _split_value(current: float, base: float, digits: int = 1, unit: String = "") -> String:
	var before := _num(base, digits)
	var after := _num(current, digits)
	var delta := after.to_float() - before.to_float()
	if is_zero_approx(delta):
		return ""
	var sign_text := "+" if delta > 0 else "−"
	return " [font_size=%d]([color=#ffffff]%s%s[/color] [color=#aaca91]%s%s%s[/color])[/font_size]" % [SUB_SIZE - 3, before, unit, sign_text, _num(absf(delta), digits), unit]


## 固定时才编译同品质单件，沿用相同的战斗公式。
static func _pinned_fight(inst: ItemInstance, wild: bool, rule_index: int, current: Dictionary, terms: Array, off: bool) -> String:
	var spec := _solo_spec(inst, wild)
	if spec == null or spec.items.is_empty():
		return ""
	var solo := spec.items[0] as CompiledItem
	var stats := spec.stats_with_opening(solo)
	var base := {}
	if rule_index >= 0 and rule_index < solo.rules.size():
		base = fight_stats(solo.rules[rule_index], stats, solo.loaded, StatMath.to_float(solo.power_mult), [])
	base["crit"] = StatMath.to_float(stats.total_of(BattleStats.CRIT_DAMAGE, BattleStats.default_base(BattleStats.CRIT_DAMAGE))) * 100.0
	var rows := fight_rows(current, base)
	if rows == fight_rows(current):
		return ""
	var widths: Array[int] = [150, Glossary.TIP_WIDTH - Glossary.COL_SLACK - 150]
	var table := Glossary.columns(rows, widths)
	return "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, _mark(TipTone.dark(table) if off else table, terms)]


## 417：两列的宽 —— 右列固定（数 + 单位，最长「21.5 火焰」「1 层灼伤」），左列拿剩下的（图标让 [method Glossary.two_widths] 按字估会估错）
const FIGHT_RIGHT := 120


static func fight_widths() -> Array[int]:
	var avail := Glossary.TIP_WIDTH - Glossary.COL_SLACK
	return [avail - FIGHT_RIGHT, FIGHT_RIGHT] as Array[int]


## 417：「战斗」小节标题（黄铜色粗体，同「下锅」）
static func fight_title() -> String:
	return "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.f_title")]


## 这一下伤害另带的条件：「每第 3 次命中无视【格挡】」（GEAR-01）、「对手每有 1 层【寒冷】，伤害 +1」（GEAR-02）；没有 = 空串
static func _hit_note(rule: AbilityRule) -> String:
	for e in rule.effects:
		if e is DealDamage and (e as DealDamage).pierce_block_every > 0:
			return UiText.t("tip.pierce_nth") % (e as DealDamage).pierce_block_every
		if e is DealDamage and (e as DealDamage).stack_bonus_of != &"":
			return (e as DealDamage).stack_line()
	return ""


## 170（作者定）：武器句「每 X 秒造成 Y 点伤害，消耗 Z 耐力」—— X = 编译后的实际周期，Y = 伤害面板，Z = 每次出手的耐力；
## 规则还施加 buff 就接「，附带【中毒】」。不是按周期自己出手、不造成伤害的规则返回空（照普通规则写）
static func weapon_sentence(rule: AbilityRule, stats: StatSet, more_gives: Array[String] = []) -> String:
	if rule == null or not (rule.cadence is CooldownCadence) or not (rule.trigger is OnSchedule):
		return ""
	var hz := rule.cadence.estimated_hz(stats) if stats != null else 1.0 / maxf(0.01, (rule.cadence as CooldownCadence).seconds)
	if hz <= 0.0:
		return ""
	var dmg := 0.0
	var pure := 0.0     # 279：写死的真实伤害点数（「其中 N 点真实伤害」）
	var type := &""
	var extras: Array[String] = []
	for e in rule.effects:
		if e is DealDamage:
			dmg += (e as CombatEffect).estimated_damage(stats) if stats != null else (e as DealDamage).amount
			if (e as DealDamage).pure and (e as DealDamage).damage_stat == &"":
				pure += (e as DealDamage).amount
			if (e as DealDamage).damage_type != DamageTypes.PHYSICAL:
				type = (e as DealDamage).damage_type
	if dmg <= 0.0:
		return ""
	var strikes := strikes_of(rule)
	var applied := {}
	var gives: Array[String] = []
	var counts := {}
	for e in rule.effects:
		var phrase := ""
		if e is ApplyStatus and (e as ApplyStatus).buff != null:
			phrase = apply_phrase(e as ApplyStatus)
			applied[(e as ApplyStatus).buff.id] = true
		elif e is ShiftAxis:
			phrase = (e as ShiftAxis).describe()     # 279：命中减速 / 易伤这类轴
		if phrase == "":
			continue
		counts[phrase] = int(counts.get(phrase, 0)) + 1
		if not gives.has(phrase):     # 279：双持一次两下，同一句只写一遍
			gives.append(phrase)
	# 双持（作者 2026-11-28）：一次出手打几下就写「攻击 N 次，每次造成 X 点」；每下都有的附带跟在「每次」后面，只出一次的另起「每次出手」
	var once: Array[String] = []
	if strikes >= 2:
		once.assign(gives.filter(func(g): return int(counts[g]) < strikes))
		gives.assign(gives.filter(func(g): return int(counts[g]) >= strikes))
	var buffs := {}
	Glossary.buffs_in_rules([rule], buffs)
	for id in buffs:
		if not applied.has(id):
			extras.append((buffs[id] as BuffDef).sentence_text())
	gives.append_array(more_gives)
	var words := _damage_words(type) if type != &"" else UiText.t("tip.damage")
	var line := ""
	if strikes >= 2:
		line = UiText.t("tip.weapon_multi") % [_num(1.0 / hz, 1), strikes, _num(dmg / strikes), words]
		pure /= strikes
	else:
		line = UiText.t("tip.weapon") % [_num(1.0 / hz, 1), _num(dmg), words]
	if pure > 0.0:
		line += UiText.t("tip.sep") + UiText.t("fx.deal_true") % _num(pure)
	# 175 补充五 / 补 5.4（作者定）：【造成伤害】和【施加元素】是两段，写成一句「造成 X 点火焰伤害，并施加 N 层灼伤」，不合成「火焰攻击」
	if not gives.is_empty():
		line += UiText.t("tip.and") % UiText.t("tip.sep").join(gives)
	if not once.is_empty():
		line += UiText.t("tip.once_per_swing") % UiText.t("tip.sep").join(once)
	var st := _stamina_of(rule, stats)
	if st > 0.0:
		line += UiText.t("tip.costs_stamina") % _num(st)
	if not extras.is_empty():
		line += UiText.t("tip.with") % bracketed(extras)
	for habit in WeaponHabits.lines(rule, stats):     # WEAPON-01
		line += UiText.t("tip.sep") + habit
	var nth := _hit_note(rule)
	if nth != "":
		line += UiText.t("tip.sep") + nth
	return line


static var _minus_re: RegEx = null


## 455：正文里的负数「-10%」改成「−10%」；只换紧挨数字、前面不是字母数字和 bbcode 符号的连字符
static func minus_sign(s: String) -> String:
	if _minus_re == null:
		_minus_re = RegEx.create_from_string("(?<![0-9A-Za-z_.=#\\-])-(?=[0-9])")
	return _minus_re.sub(s, "−", true)


## 双持：一次出手按武器自己的伤害打几下（`@deal_damage` 的个数；法杖轮读那一下不算）
static func strikes_of(rule: AbilityRule) -> int:
	var n := 0
	if rule == null:
		return 0
	for e in rule.effects:
		if e is DealDamage and not (e is FireLoaded) and (e as DealDamage).damage_stat != &"":
			n += 1
	return n


## 279（测试 v5.14）：按武器自己伤害打的那一下（`@deal_damage`）写出算完的数 ——「生命不高于 29% 时造成 N 点物理伤害」，不只写「造成物理伤害」。
## 拷一份规则，把这类效果换成写死点数的副本（只给悬浮窗写字用，定义不碰）；没有这类效果或没属性 = 原样
static func with_damage_numbers(rule: AbilityRule, stats: StatSet) -> AbilityRule:
	if rule == null or stats == null or not rule.effects.any(func(e): return e is DealDamage and (e as DealDamage).damage_stat != &""):
		return rule
	var copy := rule.duplicate(false) as AbilityRule
	var fx: Array[CombatEffect] = []
	for e in rule.effects:
		if e is DealDamage and not (e is FireLoaded) and (e as DealDamage).damage_stat != &"":
			var d := (e as DealDamage).duplicate(false) as DealDamage
			d.amount = float(_num((e as DealDamage).estimated_damage(stats)))     # 和武器句同一种取整
			d.damage_stat = &""
			fx.append(d)
		else:
			fx.append(e)
	copy.effects = fx
	return copy


## 279：开战时按武器自己的伤害出手几下（`@on_battle_start` 上只有按属性算的出手）；不是这种规则 = 0
static func opening_strikes(rule: AbilityRule) -> int:
	if rule == null or not (rule.trigger is OnBattleStart) or not rule.costs.is_empty():
		return 0
	var n := 0
	for e in rule.effects:
		if not (e is DealDamage) or (e as DealDamage).damage_stat == &"":
			return 0
		n += 1
	return n


## 286：配方词的前缀
const RECIPE_META := "recipe:"
## 298：道具词的前缀 —— 停上去开那件道具的整段悬浮窗（品质 0）
const ITEM_META := "item:"


## 286：配方词 —— 出件名按稀有度上色、下划线，停上去开配方子窗
static func recipe_word(recipe_id: StringName, out_def: ItemDef) -> String:
	return "[url=%s%s][color=@rarity%d][u]%s[/u][/color][/url]" % [RECIPE_META, recipe_id, out_def.rarity, Names.of(out_def)]


## 298：道具词 —— 名字按稀有度上色、下划线，停上去开那件道具的悬浮窗
static func item_word(def: ItemDef) -> String:
	return "[url=%s%s][color=@rarity%d][u]%s[/u][/color][/url]" % [ITEM_META, def.id, def.rarity, Names.of(def)]


static var _fuse_all: Array[RecipeDef] = []
## 305（改造 A，方案 §6.2）：玩家知道这张配方 / 认识这件道具吗 —— `func(id: StringName) -> bool`，[GameDirector] 接到 [GameFlow]。
## 没接（测试、单开面板）= 都知道
static var recipe_probe: Callable = Callable()
static var item_probe: Callable = Callable()


static func recipe_known(id: StringName) -> bool:
	return not recipe_probe.is_valid() or bool(recipe_probe.call(id))


static func item_known(id: StringName) -> bool:
	return not item_probe.is_valid() or bool(item_probe.call(id))


## 468：编辑器改了配方，下次用时重读
static func forget_recipes() -> void:
	_fuse_all.clear()


## 298：全部拼接配方（`adjacent`，第一次用时读，按 id 排）
static func fuse_recipes() -> Array[RecipeDef]:
	if _fuse_all.is_empty():
		for r in RecipeDef.load_all():
			if r.adjacent and r.inputs.size() == 2:
				_fuse_all.append(r)
		_fuse_all.sort_custom(func(a: RecipeDef, b: RecipeDef) -> bool: return String(a.id) < String(b.id))
	return _fuse_all


## 298：「可拼为：+ 搭档 → 出件　+ …」—— 标题下每行一张已知配方；搭档是道具词，出件是配方词。拼不了 = 空
static func fusions_line(def: ItemDef) -> String:
	if def == null:
		return ""
	var parts: Array[String] = []
	for r in fuse_recipes():
		var at := r.inputs.find(FusionResolve.base_of(def))     # 312 §3：赐福版列原件的配方，出件写原件（不替另一件许诺信仰）
		if at < 0 or not recipe_known(r.id):     # 305：没自己合成过的不列
			continue
		var partner := item_def(r.inputs[1 - at])
		var out_def := item_def(r.output)
		if partner == null or out_def == null:
			continue
		parts.append(UiText.t("tip.fuse_pair") % [item_word(partner), recipe_word(r.id, out_def)])
	if parts.is_empty():
		return ""
	return "[font_size=%d][color=@tip_meta]%s[/color][/font_size]" % [SUB_SIZE, "\n".join(parts)]


## 305：成品那边 ——「由 甲 与 乙 合成」（知道的配方每张一段，两个都是道具词）；不知道 = 空
static func made_from_line(def: ItemDef) -> String:
	if def == null:
		return ""
	var parts: Array[String] = []
	for r in fuse_recipes():
		if r.output != FusionResolve.base_of(def) or not recipe_known(r.id):
			continue
		var a := item_def(r.inputs[0])
		var b := item_def(r.inputs[1])
		if a != null and b != null:
			parts.append(UiText.t("tip.made_from") % [item_word(a), item_word(b)])
	if parts.is_empty():
		return ""
	return "[color=@tip_meta]%s[/color]" % "\n".join(parts)


## 298：配方词的子窗（[code]recipe:<id>[/code]）—— 出件整段悬浮窗（品质 0）+「要　甲 + 乙」（两个都是道具词）；不写怎么拼（铜徽自己会说）。查不到 = 空字典
static func recipe_full(recipe_id: StringName) -> Dictionary:
	for r in fuse_recipes():
		if r.id != recipe_id:
			continue
		var out_def := item_def(r.output)
		var a := item_def(r.inputs[0])
		var b := item_def(r.inputs[1])
		if out_def == null or a == null or b == null:
			return {}
		var full := describe_full(ItemInstance.create(out_def, 0))
		var line := UiText.t("tip.recipe_needs") % [item_word(a), item_word(b)]
		full["body"] = "\n".join(PackedStringArray(([String(full.get("body", ""))] if String(full.get("body", "")) != "" else []) + [line]))
		full["text"] = "%s\n%s" % [String(full.get("text", "")), line]
		return full
	return {}


## ITEM-STORY-01：三道刻痕，一行一道 [哪一道, 在哪张图 / 对谁, 怎么来的 / 多少]；名字查不到的那行不写
static func story_rows(inst: ItemInstance) -> Array:
	var out: Array = []
	var story := ItemStory.of(inst)
	var from := String(story.get("from", ""))
	var place := UiText.t("tip.story_camp") if ItemStory.FROM_CAMP.has(from) else _named(ContentPaths.CHAPTERS, String(story.get("map", "")))
	if from != "" and place != "":
		out.append([UiText.t("tip.story_row_from"), place, UiText.t("tip.story_" + from)])
	var best := ItemStory.clean_best(story.get("best", null))
	if not best.is_empty():
		var foe := _named(ContentPaths.ENEMIES, String(best[2]))
		if foe != "":
			out.append([UiText.t("tip.story_row_best"), foe, UiText.t("tip.story_best_" + String(best[0])) % Glossary.val(str(int(best[1])))])
	if String(story.get("back", "")) != "":
		out.append([UiText.t("tip.story_row_back"), "", UiText.t("tip.story_" + String(story["back"]))])
	return out


## 小标题、地点或对手、靠右的那一格
const STORY_WIDTHS: Array[int] = [60, 157, 130]


static func story_title() -> String:
	return "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.story")]


static func story_section(inst: ItemInstance) -> String:
	var rows := story_rows(inst)
	for row: Array in rows:
		row[0] = "[color=@tip_meta]%s[/color]" % row[0]
	return "" if rows.is_empty() else "[font_size=%d][color=@tip_fg]%s[/color][/font_size]" % [BODY_SIZE, Glossary.columns(rows, STORY_WIDTHS)]


## 按 id 取一份内容的显示名；定义没了返回空
static func _named(dir: String, id: String) -> String:
	var path := dir.path_join(id + ".tres")
	return Names.of(load(path)) if id != "" and ResourceLoader.exists(path) else ""


## 298：按 id 读道具定义（悬浮窗的道具词也用）；没有给 null
static func item_def(id: StringName) -> ItemDef:
	var path := ContentPaths.asset_file("items", String(id))
	return load(path) as ItemDef if ResourceLoader.exists(path) else null


## 279 补充二：品质标记（一档一个）
const PUNCH_ICON := "res://assets/ui/effects/axis_attack_speed_pos.png"
const QUALITY_BADGE := "res://assets/ui/tip/quality_badge_2x.png"


## 名字后的品质标记：一档一枚金菱贴图（18 像素，随字号档放大）
static func quality_marks(n: int) -> String:
	var px := UiTheme.sz(18)
	return ("[img=%dx%d]%s[/img]" % [px, px, QUALITY_BADGE]).repeat(n)


## 221 F1：一串状态 / 反应名 —— 中文「【甲】【乙】」，英文「A, B」
## 279：自带属性的数值；暴击这类按百分数显示的轴写成「15%」（存的是 0.15）
static func base_stat_text(key: StringName, v: float) -> String:
	var axis := StatAxes.axis_for_stat(key)
	if axis != &"" and bool(StatAxes.info(axis).get("pct", false)):
		return "%s%%" % StatAxes._num(v * 100.0)
	return _num(v)


static func bracketed(names: Array[String]) -> String:
	var out: Array[String] = []
	for n in names:
		out.append(UiText.t("tip.bracket") % n)
	return UiText.t("tip.bracket_sep").join(out)


## 这条规则的时机是不是「这件武器自己出手时」
static func _fires_itself(rule: AbilityRule) -> bool:
	return rule.trigger is OnItemFired and rule.trigger.describe() == UiText.t("trig.self_fired")


## 没有条件、冷却和次数，效果全是给状态的规则 → 那几句；带着别的返回空（整句照写）
static func _given_only(rule: AbilityRule) -> Array[String]:
	var out: Array[String] = []
	if not rule.costs.is_empty() or rule.cadence != null:
		return out
	for e in rule.effects:
		if _given_key(e) == "" or not _given_phrase(e, _given_stacks(e)).right(1).is_valid_int():
			return [] as Array[String]
		out.append(_given_phrase(e, _given_stacks(e)))
	return out


## 一条效果给的是哪种状态 / 轴（同一种给同一方的合成一句）；不是给状态的返回空
static func _given_key(e: CombatEffect) -> String:
	if e is ApplyStatus and (e as ApplyStatus).buff != null:
		return "%s:%d:%s" % [(e as ApplyStatus).buff.id, (e as ApplyStatus).target, (e as ApplyStatus).per_stack]
	return (e as ShiftAxis).describe() if e is ShiftAxis else ""


static func _given_stacks(e: CombatEffect) -> int:
	return maxi(1, (e as ApplyStatus).stacks) if e is ApplyStatus else (e as ShiftAxis).delta


static func _given_phrase(e: CombatEffect, total: int) -> String:
	if e is ApplyStatus:
		return EffectSays.gain((e as ApplyStatus).target, _status_words((e as ApplyStatus).buff, total))
	var sum := (e as ShiftAxis).duplicate() as ShiftAxis
	sum.delta = total
	return sum.describe()


## 175 补充五：「对手获得灼伤×2」/「自身获得【血怒】×1」
static func apply_phrase(e: ApplyStatus) -> String:
	return EffectSays.gain(e.target, _status_words(e.buff, e.stacks))


static func _status_words(buff: BuffDef, n: int) -> String:
	return EffectSays.status(buff, n, buff.sentence_text())


## 道具简写（[member ItemDef.applies]）的几段「对手获得灼伤×N」
static func applies_phrases(list: Array) -> Array[String]:
	var out: Array[String] = []
	for a in list:
		var ea := a as ElementApply
		if ea != null and ea.buff != null:
			out.append(EffectSays.gain(CombatEffect.Target.OPPONENT, _status_words(ea.buff, ea.stacks)))
	return out


## 175 补充五：道具自己的「造成伤害后施加」简写没有武器句可并时，单写一行 ——「打中后施加 1 层灼伤」
static func applies_line(rule: AbilityRule) -> String:
	var gives: Array[String] = []
	for e in rule.effects:
		if e is ApplyStatus and (e as ApplyStatus).buff != null:
			gives.append(apply_phrase(e as ApplyStatus))
	return UiText.t("tip.on_hit") % UiText.t("tip.sep").join(gives) if not gives.is_empty() else ""


## 175：「可引发：爆燃、燃血」—— 这件带的元素 × 同一块棋盘上（别的道具和它自己）带的元素，反应表里有的；不带元素、或凑不成反应的不写
static func reactions_line(spec: CombatantSpec, compiled: CompiledItem) -> String:
	if spec == null or compiled == null:
		return ""
	var mine := ReactionResolver.elements_of_item(compiled)
	if mine.is_empty():
		return ""
	var pool: Array = mine.duplicate()
	for it in spec.items:
		if (it as CompiledItem).source_uid == compiled.source_uid:
			continue
		for el in ReactionResolver.elements_of_item(it):
			if not pool.has(el):
				pool.append(el)
	var names: Array[String] = []
	for def in ReactionResolver.reactions_between(mine, pool):
		names.append(Names.of(def))
	if names.is_empty():
		return ""
	return "[color=@grant]%s[/color]" % (UiText.t("tip.can_trigger") % bracketed(names))


## 171 §4：法杖的装载行 ——「【装载】Ⅰ 明亮的火焰魔晶石　剩 N 次」，一颗晶石一行（175：按轮读的顺时针顺序，罗马数字是第几颗；
## 冷却写在上面的轮读句里；作者 2026-10-16：几颗时每行接着写这颗那一下的效果「：Y 点火焰伤害，并施加 1 层灼伤」）。不轮读的宿主按 uid 排、不标序号
static func load_lines(inst: ItemInstance, board: GridInventory, spec: CombatantSpec, stats: StatSet) -> Array[String]:
	var out: Array[String] = []
	if spec == null or inst.def.adjacency == null or not inst.def.adjacency.has_load() or board == null:
		return out
	var uids: Array = []
	var compiled := spec.item_of(inst.uid)
	if compiled != null and not compiled.loaded.is_empty():
		for e in compiled.loaded:
			uids.append(int(e["uid"]))
	else:
		for c in spec.loads:
			if int(spec.loads[c]) == inst.uid:
				uids.append(int(c))
		uids.sort()
	var numbered := compiled != null and not compiled.loaded.is_empty()
	# 作者 2026-10-16：几颗时每颗一行写它那一下的效果（顺时针；一颗时上面的轮读句已经写了）
	var shots: Array[String] = []
	if numbered and compiled.loaded.size() > 1 and inst.def.combat != null:
		for r in inst.def.combat.rules:
			if r is AbilityRule and (r as AbilityRule).cadence is CycleCadence:
				shots = cycle_shots(r, stats, compiled.loaded, StatMath.to_float(compiled.power_mult))
				break
	for i in uids.size():
		var crystal := board.get_item(uids[i])
		if crystal == null:
			continue
		var head := "%s " % TextTemplate.roman(i + 1) if numbered else ""
		var parts: Array[String] = [head + Names.of_item(crystal) + (UiText.t("tip.colon") + shots[i] if i < shots.size() else "")]
		if crystal.def.wear != null:
			parts.append(UiText.t("tip.charges_left") % crystal.charges())
		out.append("%s[color=@grant]%s[/color]" % [icon("load"), UiText.t("tip.gap").join(parts)])
	return out


## 175（作者定）：法杖的轮读句 —— 没放晶石「没放晶石：物理 Y，每 Z 秒」；一颗「装载一颗：火 Y，每 Z 秒」；
## 几颗「装载 N 颗，顺时针轮流：颗间 X 秒，一轮后歇 Z 秒」（作者 2026-10-16：每颗的「火 Y」各写一行装载行，[method cycle_shots]）。Y 含暴击期望、晶石加的伤害；X / Z 已除急速
## 273：[param mult] = 杖的威力系数（一下整下乘它、向下取整）
static func cycle_sentence(rule: AbilityRule, stats: StatSet, loaded: Array[Dictionary], mult: float = 1.0) -> String:
	var cad := rule.cadence as CycleCadence
	var p := cad.periods(stats)
	var b := _cycle_base(rule, stats)
	var base := float(b[0])
	var base_type: StringName = b[1]
	var line := ""
	var sfx := "_ammo" if shoots_ammo(rule) else ""     # 279 补充一：弓弩装的是箭
	if loaded.is_empty():
		line = UiText.t("tip.cycle_empty" + sfx) % [_num(p.y, 1), _num(_powered(base, stats, 0.0, mult)), _damage_words(base_type)]
	elif loaded.size() == 1:
		line = UiText.t("tip.cycle_one" + sfx) % [_num(p.y, 1), cycle_shots(rule, stats, loaded, mult)[0]]
	elif sfx != "":
		line = UiText.t("tip.cycle_many_ammo") % [loaded.size(), _num(p.y, 1)]
	else:
		# 作者 2026-10-16：几颗时每颗的效果各写一行（下面的装载行，顺时针），这句只写轮法与两种冷却
		line = UiText.t("tip.cycle_many") % [loaded.size(), _num(p.x, 1), _num(p.y, 1)]
	var st := _stamina_of(rule, stats)
	if rule.free_when_loaded and not loaded.is_empty():
		line += UiText.t("tip.free_loaded")     # 247：装着晶石不耗耐力
	elif st > 0.0:
		line += UiText.t("tip.costs_stamina_each") % _num(st)
		if rule.free_when_loaded:
			line += UiText.t("tip.free_loaded_hint")
	return line


## 没装晶石时多写一行：几个装载槽、装上后怎么轮（说明留给作者后，这些只在这里写）
static func cycle_slots(def: ItemDef, rule: AbilityRule, stats: StatSet) -> String:
	var p := (rule.cadence as CycleCadence).periods(stats)
	var n := def.adjacency.load_cells.size() if def.adjacency != null else 0
	if shoots_ammo(rule):
		return UiText.tn("tip.cycle_slots_ammo", n) % n
	return UiText.tn("tip.cycle_slots", n) % [n, _num(p.x, 1), _num(p.y, 1)]


## 279 补充一：这条轮读规则射的是箭（弓弩）
static func shoots_ammo(rule: AbilityRule) -> bool:
	for e in rule.effects:
		if e is FireLoaded and (e as FireLoaded).ammo:
			return true
	return false


## 273：一下的伤害 = floor((属性伤害 + [param extra]) × [param mult]) × 暴击期望（[param base] 是含暴击期望的属性伤害）
static func _powered(base: float, stats: StatSet, extra: float, mult: float) -> float:
	var raw := StatMath.to_float(stats.total_of(BattleStats.DAMAGE)) if stats != null else 0.0
	var crit := base / raw if raw > 0.0 else 1.0
	if raw <= 0.0:
		return (base + extra) * mult
	var hit := raw + extra
	if mult != 1.0:
		hit = floorf(hit * mult + 0.0001)
	return hit * crit


## 273：一件道具的威力系数（编译了取编译的，没编译取道具表的）
static func power_of(profile: CombatProfile, compiled: CompiledItem) -> float:
	if compiled != null:
		return StatMath.to_float(compiled.power_mult)
	return profile.power_mult if profile != null else 1.0


## 轮读规则的底子：[一下的伤害（含暴击期望）, 伤害类型]
static func _cycle_base(rule: AbilityRule, stats: StatSet) -> Array:
	var base := 0.0
	var base_type := DamageTypes.PHYSICAL
	for e in rule.effects:
		if e is DealDamage:
			base += (e as CombatEffect).estimated_damage(stats) if stats != null else (e as DealDamage).amount
			base_type = (e as DealDamage).damage_type
	return [base, base_type]


## 175 补 5.4（作者定）：轮读表里每颗晶石那一下 ——「Y 点火焰伤害，并施加 1 层灼伤」；不施加的（没有施加规则的晶石）只写伤害。
## Y 含暴击期望（晶石加的那部分一样吃）
static func cycle_shots(rule: AbilityRule, stats: StatSet, loaded: Array[Dictionary], mult: float = 1.0) -> Array[String]:
	var b := _cycle_base(rule, stats)
	var base := float(b[0])
	var out: Array[String] = []
	for e in loaded:
		var dmg := _powered(base, stats, StatMath.to_float(int(e.get("damage", 0))), mult * StatMath.to_float(ArrowTrick.rate_of(e)))     # 273：整下乘威力系数
		var pure := int(e.get("true", 0))     # 279：箭的真实伤害另算一下，句子写总数和其中几点
		var shot := UiText.t("tip.shot") % [_num(dmg + StatMath.to_float(pure)), _damage_words(StringName(e.get("type", b[1])))]
		if ArrowTrick.hits_of(e) > 1:
			shot = UiText.t("tip.shot_split") % [shot, ArrowTrick.hits_of(e)]     # ARROW-01
		if pure > 0:
			shot += UiText.t("tip.sep") + UiText.t("fx.deal_true") % _num(StatMath.to_float(pure))
		var give := _loaded_apply(e)
		if give != "":
			shot += UiText.t("tip.and") % give
		out.append(shot)
	return out


## 「火焰伤害」（物理也写出来：轮读句里要分清这一下是什么）
static func _damage_words(type: StringName) -> String:
	return UiText.t("tip.damage_of") % Glossary.damage_type_name(type)


## 轮读表一颗晶石打中后施加的那一句（「施加 1 层【灼伤】」）；不施加 = 空
static func _loaded_apply(entry: Dictionary) -> String:
	var app: Dictionary = entry.get("applies", {})
	var b := ReactionResolver.mark_buff(StringName(String(app.get("buff", ""))))
	if b == null:
		return ""
	return EffectSays.gain(CombatEffect.Target.OPPONENT, _status_words(b, int(app.get("stacks", 1))))


## 171 §4：法杖的装载行 ——「【装载】Ⅰ 明亮的火焰魔晶石　剩 N 次」，一颗晶石一行（175：按轮读的顺时针顺序，罗马数字是第几颗；
## 冷却写在上面的轮读句里；作者 2026-10-16：几颗时每行接着写这颗那一下的效果「：Y 点火焰伤害，并施加 1 层灼伤」）。不轮读的宿主按 uid 排、不标序号
static func load_lines(inst: ItemInstance, board: GridInventory, spec: CombatantSpec, stats: StatSet) -> Array[String]:
	var out: Array[String] = []
	if spec == null or inst.def.adjacency == null or not inst.def.adjacency.has_load() or board == null:
		return out
	var uids: Array = []
	var compiled := spec.item_of(inst.uid)
	if compiled != null and not compiled.loaded.is_empty():
		for e in compiled.loaded:
			uids.append(int(e["uid"]))
	else:
		for c in spec.loads:
			if int(spec.loads[c]) == inst.uid:
				uids.append(int(c))
		uids.sort()
	var numbered := compiled != null and not compiled.loaded.is_empty()
	# 作者 2026-10-16：几颗时每颗一行写它那一下的效果（顺时针；一颗时上面的轮读句已经写了）
	var shots: Array[String] = []
	if numbered and compiled.loaded.size() > 1 and inst.def.combat != null:
		for r in inst.def.combat.rules:
			if r is AbilityRule and (r as AbilityRule).cadence is CycleCadence:
				shots = cycle_shots(r, stats, compiled.loaded, StatMath.to_float(compiled.power_mult))
				break
	for i in uids.size():
		var crystal := board.get_item(uids[i])
		if crystal == null:
			continue
		var head := "%s " % TextTemplate.roman(i + 1) if numbered else ""
		var parts: Array[String] = [head + Names.of_item(crystal) + (UiText.t("tip.colon") + shots[i] if i < shots.size() else "")]
		if crystal.def.wear != null:
			parts.append(UiText.t("tip.charges_left") % crystal.charges())
		out.append("%s[color=@grant]%s[/color]" % [icon("load"), UiText.t("tip.gap").join(parts)])
	return out


## 175（作者定）：法杖的轮读句 —— 没放晶石「没放晶石：物理 Y，每 Z 秒」；一颗「装载一颗：火 Y，每 Z 秒」；
## 几颗「装载 N 颗，顺时针轮流：颗间 X 秒，一轮后歇 Z 秒」（作者 2026-10-16：每颗的「火 Y」各写一行装载行，[method cycle_shots]）。Y 含暴击期望、晶石加的伤害；X / Z 已除急速
## 273：[param mult] = 杖的威力系数（一下整下乘它、向下取整）
static func cycle_sentence(rule: AbilityRule, stats: StatSet, loaded: Array[Dictionary], mult: float = 1.0) -> String:
	var cad := rule.cadence as CycleCadence
	var p := cad.periods(stats)
	var b := _cycle_base(rule, stats)
	var base := float(b[0])
	var base_type: StringName = b[1]
	var line := ""
	var sfx := "_ammo" if shoots_ammo(rule) else ""     # 279 补充一：弓弩装的是箭
	if loaded.is_empty():
		line = UiText.t("tip.cycle_empty" + sfx) % [_num(p.y, 1), _num(_powered(base, stats, 0.0, mult)), _damage_words(base_type)]
	elif loaded.size() == 1:
		line = UiText.t("tip.cycle_one" + sfx) % [_num(p.y, 1), cycle_shots(rule, stats, loaded, mult)[0]]
	elif sfx != "":
		line = UiText.t("tip.cycle_many_ammo") % [loaded.size(), _num(p.y, 1)]
	else:
		# 作者 2026-10-16：几颗时每颗的效果各写一行（下面的装载行，顺时针），这句只写轮法与两种冷却
		line = UiText.t("tip.cycle_many") % [loaded.size(), _num(p.x, 1), _num(p.y, 1)]
	var st := _stamina_of(rule, stats)
	if rule.free_when_loaded and not loaded.is_empty():
		line += UiText.t("tip.free_loaded")     # 247：装着晶石不耗耐力
	elif st > 0.0:
		line += UiText.t("tip.costs_stamina_each") % _num(st)
		if rule.free_when_loaded:
			line += UiText.t("tip.free_loaded_hint")
	return line


## 没装晶石时多写一行：几个装载槽、装上后怎么轮（说明留给作者后，这些只在这里写）
static func cycle_slots(def: ItemDef, rule: AbilityRule, stats: StatSet) -> String:
	var p := (rule.cadence as CycleCadence).periods(stats)
	var n := def.adjacency.load_cells.size() if def.adjacency != null else 0
	if shoots_ammo(rule):
		return UiText.tn("tip.cycle_slots_ammo", n) % n
	return UiText.tn("tip.cycle_slots", n) % [n, _num(p.x, 1), _num(p.y, 1)]


## 279 补充一：这条轮读规则射的是箭（弓弩）
static func shoots_ammo(rule: AbilityRule) -> bool:
	for e in rule.effects:
		if e is FireLoaded and (e as FireLoaded).ammo:
			return true
	return false


## 273：一下的伤害 = floor((属性伤害 + [param extra]) × [param mult]) × 暴击期望（[param base] 是含暴击期望的属性伤害）
static func _powered(base: float, stats: StatSet, extra: float, mult: float) -> float:
	var raw := StatMath.to_float(stats.total_of(BattleStats.DAMAGE)) if stats != null else 0.0
	var crit := base / raw if raw > 0.0 else 1.0
	if raw <= 0.0:
		return (base + extra) * mult
	var hit := raw + extra
	if mult != 1.0:
		hit = floorf(hit * mult + 0.0001)
	return hit * crit


## 273：一件道具的威力系数（编译了取编译的，没编译取道具表的）
static func power_of(profile: CombatProfile, compiled: CompiledItem) -> float:
	if compiled != null:
		return StatMath.to_float(compiled.power_mult)
	return profile.power_mult if profile != null else 1.0


## 轮读规则的底子：[一下的伤害（含暴击期望）, 伤害类型]
static func _cycle_base(rule: AbilityRule, stats: StatSet) -> Array:
	var base := 0.0
	var base_type := DamageTypes.PHYSICAL
	for e in rule.effects:
		if e is DealDamage:
			base += (e as CombatEffect).estimated_damage(stats) if stats != null else (e as DealDamage).amount
			base_type = (e as DealDamage).damage_type
	return [base, base_type]


## 175 补 5.4（作者定）：轮读表里每颗晶石那一下 ——「Y 点火焰伤害，并施加 1 层灼伤」；不施加的（没有施加规则的晶石）只写伤害。
## Y 含暴击期望（晶石加的那部分一样吃）
static func cycle_shots(rule: AbilityRule, stats: StatSet, loaded: Array[Dictionary], mult: float = 1.0) -> Array[String]:
	var b := _cycle_base(rule, stats)
	var base := float(b[0])
	var out: Array[String] = []
	for e in loaded:
		var dmg := _powered(base, stats, StatMath.to_float(int(e.get("damage", 0))), mult * StatMath.to_float(ArrowTrick.rate_of(e)))     # 273：整下乘威力系数
		var pure := int(e.get("true", 0))     # 279：箭的真实伤害另算一下，句子写总数和其中几点
		var shot := UiText.t("tip.shot") % [_num(dmg + StatMath.to_float(pure)), _damage_words(StringName(e.get("type", b[1])))]
		if ArrowTrick.hits_of(e) > 1:
			shot = UiText.t("tip.shot_split") % [shot, ArrowTrick.hits_of(e)]     # ARROW-01
		if pure > 0:
			shot += UiText.t("tip.sep") + UiText.t("fx.deal_true") % _num(StatMath.to_float(pure))
		var give := _loaded_apply(e)
		if give != "":
			shot += UiText.t("tip.and") % give
		out.append(shot)
	return out


## 「火焰伤害」（物理也写出来：轮读句里要分清这一下是什么）
static func _damage_words(type: StringName) -> String:
	return UiText.t("tip.damage_of") % Glossary.damage_type_name(type)


## 轮读表一颗晶石打中后施加的那一句（「施加 1 层【灼伤】」）；不施加 = 空
static func _loaded_apply(entry: Dictionary) -> String:
	var app: Dictionary = entry.get("applies", {})
	var b := ReactionResolver.mark_buff(StringName(String(app.get("buff", ""))))
	if b == null:
		return ""
	return EffectSays.gain(CombatEffect.Target.OPPONENT, _status_words(b, int(app.get("stacks", 1))))


## 一条增益槽给出去的效果：图标 + 增益色
static func slot_rule(text: String) -> String:
	return "%s[color=@grant]%s[/color]" % [icon("grant"), text]


## 171 §4：晶石自己的那一行 ——「装在：魔法杖」/「装在：魔法杖（另一把法杖的装载槽也压着它：后放的优先）」/「闲置：没放在法杖的装载槽上」
static func load_status_line(inst: ItemInstance, board: GridInventory, spec: CombatantSpec) -> String:
	var host := -1
	if board != null and board.has_item(inst.uid):
		# 晶石自己没有战斗档（编不出 spec）：直接问装载归属
		var loads := spec.loads if spec != null else BattleCompiler.load_assignments(board)
		host = int(loads.get(inst.uid, -1))
	if host < 0:
		return "[color=@dim]%s[/color]" % UiText.t("tip.idle_ammo" if inst.def.has_tag(&"ammo") else "tip.idle")     # 279 补充一：箭等弓弩
	var staff := board.get_item(host)
	var line := UiText.t("tip.socketed_in") % (Names.of_item(staff) if staff != null else "?")
	if BattleCompiler.load_claimants(board, inst.uid).size() > 1:
		line += UiText.t("tip.contested")
	return line


## 170：数字给人看 —— 整数不带小数，别的保留 [param digits] 位
static func _num(v: float, digits: int = 1) -> String:
	if TextTemplate.is_whole(v):
		return str(roundi(v))
	return String.num(v, digits)


## 套装的名字（套装库里查；没有就原 id）
static func set_name_of(id: StringName) -> String:
	if id == &"":
		return ""
	if _sets == null:
		_sets = SetDatabase.new()
		_sets.load_dir()
	var d := _sets.get_def(id)
	return Names.of(d) if d != null and Names.of(d) != "" else String(id)


## 148：耐久那一行（「耐久 2 / 3：每供给一场少一次，用完就碎」；碎了写不再供给）。208：写了换成什么就说「用完碎成碎晶」
## 作者 11-27（确认清单 71，A 的小节标题 + B 的角色实得）：食材的「下锅」小节正文 —— 每项一行两列（左名字、右数）：
## 加成（金色粗体；百分比的在名字后面挂小字「马库斯 +2.6」= 对当前角色实际加多少，固定值对谁都一样不写）、饱腹（0 不写）；
## 器官一条特性一行，好处绿、代价红，好处在前。不是食材 / 表里没有返回空
static func canteen_line(def: ItemDef) -> String:
	if Cookware.is_ware(def):
		return Cookware.does(def.id) + "\n" + UiText.t("ware.move_tip")
	if not Canteen.is_ingredient(def):
		return ""
	var rows: Array = []
	if OrganTraits.is_organ(def):     # 395：器官下锅给特性（好处在前）
		for r in OrganTraits.rows(def.eat_trait):
			rows.append([EffectRows.with_icons(String(r[0])), "[b][color=%s]%s[/color][/b]" % [POT_GOOD if bool(r[2]) else POT_BAD, String(r[1])]])
	else:
		var e := Canteen.entry_of(def)
		if e.is_empty():
			return ""
		var stat := StringName(e["stat"])
		var meal := Canteen.single_meal(def)
		var name := UiText.t("canteen.stat_" + String(stat))
		var amount := "+" + Canteen.num(float(e["flat"])) if e.has("flat") else "+%s%%" % Canteen.num(float(e["pct"]))
		if stat == BattleStats.REGEN_HP:     # 作者 12-12：水果给 buff 层数（固定值 =【回春】，百分比 =【再生】）
			var v := float(e.get("flat", e.get("pct", 0.0)))
			name = "[%s] " % UiText.t("trig.battle_start") + EffectSays.gain(CombatEffect.Target.SELF, UiText.t("tip.bracket") % StatAxes.name_of(StatAxes.REGEN_HP if e.has("flat") else StatAxes.REGEN_HP_PCT, 1))
			amount = "×" + Canteen.num(v)
			rows.append([EffectRows.with_icons(name) + "[b][color=%s]%s[/color][/b]" % [POT_VAL, amount], ""])     # 一整句放左栏（右栏窄，「×5」会折行）
			name = ""
		var ch := Canteen.viewer     # 355：对当前角色实际加多少，玩家不用自己算固定值和百分比哪个划算
		# 11-27：只有百分比才要折算；固定值对谁都一样，再写一遍带角色名的同数会被看成「直接吃的效果」（食材局里不能吃）
		if ch != null and e.has("pct") and stat != BattleStats.REGEN_HP and not (stat == Canteen.CARRY and ch.weight_capacity <= 0):
			name += _pot_gain(ch, Canteen.gain_for(ch, meal, stat))
		if name != "":
			rows.append([name, "[b][color=%s]%s[/color][/b]" % [POT_VAL, amount]])
		for more in Canteen.adds_of(def).slice(1):     # MEAL-WORTH-01：肉的生命上限、菜的护甲
			var much := "+" + Canteen.num(float(more["flat"])) if more.has("flat") else "+%s%%" % Canteen.num(float(more["pct"]))
			var label := UiText.t("canteen.stat_" + String(more["stat"]))
			if ch != null and more.has("pct") and more["stat"] == BattleStats.MAX_HP:     # 护甲看穿什么，角色自己没有，不折算
				label += _pot_gain(ch, roundf(Canteen.gain_for(ch, meal, BattleStats.MAX_HP)))
			rows.append([label, "[b][color=%s]%s[/color][/b]" % [POT_VAL, much]])
	var sat := int(Canteen.entry_of(def).get("satiety", 0))
	if sat > 0:
		rows.append([UiText.t("canteen.satiety_name"), "[b][color=%s]+%d[/color][/b]" % [POT_VAL, sat]])
	if rows.is_empty():
		return ""
	var widths := Glossary.two_widths(rows)     # 右栏是粗体，比按字估的宽一点：「+10.2%」会把 % 折下去
	return Glossary.columns(rows, [widths[0] - 20, widths[1] + 20] as Array[int])


## 「下锅」里属性名后面挂的「安德烈乌斯 +18.7」
static func _pot_gain(ch: CharacterDef, gain: float) -> String:
	return "　[font_size=%d][color=%s]%s[/color][/font_size] [font_size=%d][b][color=%s]+%s[/color][/b][/font_size]" % [FOOT_SIZE, POT_WHO, Names.of(ch), FOOT_SIZE + 1, POT_WHO_VAL, Canteen.num(gain)]


## 作者 12-11 / 12-12：能直接吃的道具写两行 ——「可食用：耐力上限 +80，耐力回复 +4」+「饱腹度 6」。
## 普通食物写吃下后的属性，酒水写开战带的层数，水果写下锅那一行的每秒回复；步数是基数（实际吃下 ±1）
static func eat_line(def: ItemDef) -> String:
	var rows := eat_rows(def)
	var title := "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.eat_head")]
	return title + "\n" + Glossary.columns(rows, Glossary.two_widths(rows, BODY_SIZE))


## 作者 12-23：「可食用」每项一行，名称左、数值右（和「下锅」同一套两列）；饱腹度最后一行，同一右边线。
## 生命上限、耐力上限这类战斗外也看得到的属性写原名和数；战斗内的轴写「[开战时]【耐力回复】」「×6」
static func eat_rows(def: ItemDef) -> Array:
	var rows: Array = []
	if FoodModule.is_fruit(def):     # 作者 12-12：水果给 buff 层数（固定值 =【回春】，百分比 =【再生】）
		var st := FoodModule.fruit_stacks(def)
		if st.x > 0:
			rows.append(axis_row(StatAxes.REGEN_HP, st.x))
		if st.y > 0:
			rows.append(axis_row(StatAxes.REGEN_HP_PCT, st.y))
	else:
		if def.combat != null:
			for key in def.combat.base_stats:
				var stat := StringName(String(key))
				var v := float(def.combat.base_stats[key])
				var name := UiText.t("card.stat_max_hp") if stat == BattleStats.MAX_HP else Glossary.stat_name(stat)     # 455：生命上限
				var axis := StatAxes.axis_for_stat(stat)
				var num := "%s%%" % StatAxes._num(v * 100.0) if axis != &"" and bool(StatAxes.info(axis).get("pct", false)) else Canteen.num(v)
				rows.append([name, value_cell(("+" if v >= 0.0 else "") + num)])
		for a in def.eat_axes:     # 酒水、食物的回复：吃下后开战带的轴
			rows.append(axis_row(StringName(String(a)), int(def.eat_axes[a])))
	for row in DishRoad.rows(def):     # DISH-01
		rows.append([row[0], value_cell(row[1])])
	rows.append([UiText.t("tip.eat_satiety_name"), value_cell(str(FoodModule.steps_of(def)))])
	return rows


## 两列的右格：粗体
static func value_cell(v: String) -> String:
	return "[b]%s[/b]" % v


## 战斗内基础轴的一行：「[开战时]【回春】」 |「×2」
static func axis_row(axis: StringName, stacks: int) -> Array:
	return ["[%s] %s" % [UiText.t("trig.battle_start"), EffectSays.gain(CombatEffect.Target.SELF, EffectSays.named(StatAxes.name_of(axis, stacks)))], value_cell("×%d" % absi(stacks))]


## 「下锅」小节的标题（黄铜色粗体）
static func pot_title() -> String:
	return "[font_size=%d][b][color=%s]%s[/color][/b][/font_size]" % [SUB_SIZE, POT_TITLE, UiText.t("canteen.pot_title")]


static func wear_line(inst: ItemInstance) -> String:
	var w := inst.def.wear
	if inst.is_broken():
		return "[color=#%s]%s[/color]" % [DIM_HEX, UiText.t("tip.wear_broken") % w.max_charges]
	var end := UiText.t("tip.wear_end")
	if w.vanish_when_empty:
		end = UiText.t("tip.wear_end_vanish")     # 279 补充一：射空的箭捆没了
	elif w.broken_into != &"":
		end = UiText.t("tip.wear_end_into") % TextTemplate.render("{item:%s}" % w.broken_into)
	return UiText.t("tip.wear") % [inst.charges(), w.max_charges, end]


## 207：生长那几行 —— 「生长：茎叶（再 6 步绽放）· 已扎根」，然后每阶一行（到了的亮、没到的灰），抽中的额外效果各一行。
## [param dormant] 真：自然之神不是当前信仰，整块灰、写一句不长
static func growth_lines(inst: ItemInstance, board: GridInventory = null, dormant: bool = false) -> Array[String]:
	var out: Array[String] = []
	var g := inst.def.growth
	var stage := GrowthProfile.stage_of(inst)
	var nxt := GrowthProfile.next_stage(inst)
	var head := UiText.t("tip.growth") % GrowthProfile.stage_name(inst)
	if nxt != null:
		head += UiText.t("tip.growth_next") % [maxi(1, nxt.after - GrowthProfile.ticks_of(inst)), nxt.name_in()]
	else:
		head += UiText.t("tip.growth_done")
	if board != null and board.has_item(inst.uid) and board.growth_locks:
		if GrowthProfile.locks_bag(inst):
			head += UiText.t("tip.rooted_bag")
		elif GrowthProfile.locks_item(inst):
			head += UiText.t("tip.rooted")
	if dormant:
		head += UiText.t("tip.growth_dormant")
	out.append("[color=#%s]%s[/color]" % [DIM_HEX, head] if dormant else head)
	for i in g.stages.size():
		var st := g.stages[i]
		var lock := UiText.t("tip.lock_bag") if st.locks_bag() else (UiText.t("tip.lock_item") if st.locks_item() else "")
		var line := UiText.t("tip.stage_line") % [st.name_in(), st.effect_text(), lock]
		var lit := i + 1 == stage and not dormant
		out.append(EffectRows.mark("[color=@grant]%s[/color]" % line if lit else "[color=#%s]%s[/color]" % [DIM_HEX, line]))
		if not st.bonus_pool.is_empty() and i + 1 != stage:
			out.append("[color=#%s]%s[/color]" % [DIM_HEX, UiText.t("tip.bonus_pool") % [st.bonus_pool.size(), mini(st.bonus_count, st.bonus_pool.size())]])
	for b in GrowthProfile.bonuses_of(inst):
		var bl := UiText.t("tip.bonus_extra") % b.effect_text()
		out.append("[color=#%s]%s[/color]" % [DIM_HEX, bl] if dormant else "[color=@grant]%s[/color]" % bl)
	return out


## 当前进度和下一阶收益跟随实例；升阶路线由固定浮窗展开。
static func honor_card(inst: ItemInstance) -> Dictionary:
	var growth := inst.def.growth
	var rank := GrowthProfile.stage_of(inst)
	var points := GrowthProfile.honor_of(inst)
	var next := GrowthProfile.next_stage(inst)
	var name := GrowthProfile.stage_name(inst)
	var current := GrowthProfile.adjacency_of(inst)
	var target := next.adjacency_over(inst.def.adjacency) if next != null else current
	var start := growth.stages[rank - 1].after if rank > 0 else 0
	var heading := UiText.t("tip.honor") % [name, points]
	heading += UiText.t("tip.honor_next") % next.after if next != null else UiText.t("tip.honor_done")
	var area := UiText.t("tip.honor_cells") % target.grant_cells.size()
	if next != null and rank > 0 and current.grant_cells.size() != target.grant_cells.size():
		area = "%d → %s" % [current.grant_cells.size(), area]
	var rows := [[UiText.t("tip.honor_range"), area]]
	for mod in target.grant_mods:
		var label := Glossary.stat_name(mod.stat)
		if mod.stat == BattleStats.DAMAGE:
			label = UiText.t("tip.honor_weapon_damage")
		elif mod.stat == BattleStats.HASTE:
			label = UiText.t("tip.attack_speed")
		elif mod.stat == BattleStats.STAMINA_COST:
			label = UiText.t("tip.f_stamina")
		var value := Glossary.mod_text(mod).trim_prefix(Glossary.stat_name(mod.stat)).strip_edges()
		if next != null:
			for old in current.grant_mods:
				if old.stat == mod.stat and old.mode == mod.mode and old.amount != mod.amount:
					value = Glossary.mod_text(old).trim_prefix(Glossary.stat_name(old.stat)).strip_edges() + " → " + value
					break
		rows.append([label, "[color=#aaca91]%s[/color]" % value])
	var title := UiText.t("tip.honor_upcoming") % next.name_in() if next != null else UiText.t("tip.honor_final")
	var benefit_widths: Array[int] = [150, HONOR_AVAIL - 150]
	var summary := "[center][color=%s]%s[/color][/center]%s" % [POT_TITLE, title, Glossary.columns(rows, benefit_widths)]
	summary += "\n" + honor_rewards(growth)
	var route_rows := [[UiText.t("tip.honor_rank"), UiText.t("tip.honor_threshold"), UiText.t("tip.honor_range")]]
	for i in growth.stages.size() + 1:
		var st := growth.stages[i - 1] if i > 0 else null
		var adj := st.adjacency_over(inst.def.adjacency) if st != null else inst.def.adjacency
		var rank_name := st.name_in() if st != null else Names.pick(growth.stage0_names, growth.stage0_name)
		if i == rank:
			rank_name += " · " + UiText.t("tip.honor_current")
		route_rows.append([honor_badge(inst, i, 19) + rank_name, str(st.after if st != null else 0), UiText.t("tip.honor_cells") % adj.grant_cells.size()])
	var route := "[center][font_size=%d][color=%s]%s[/color][/font_size][/center]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.honor_route")]
	var widths := _route_widths(route_rows)
	route += "[font_size=%d]%s[/font_size]" % [SUB_SIZE, Glossary.columns(route_rows, widths)]
	return {"heading": "[font_size=%d][b]%s[/b][/font_size]" % [SUB_SIZE, heading], "badge": honor_badge(inst, rank, 62), "summary": summary, "route": route,
		"progress": clampf(float(points - start) / maxi(1, next.after - start), 0.0, 1.0) if next != null else 1.0,
		"remaining": UiText.t("tip.honor_remaining") % [maxi(0, next.after - points), next.name_in()] if next != null else ""}


## 军功牌正文两张表可用的宽：固定浮窗正文超高会出竖滚动条，表要给它让出这一条，否则整表被挤出左右两边
const HONOR_AVAIL := Glossary.TIP_WIDTH - Glossary.COL_SLACK - 16


## 升阶路线三列的宽：按字估（副行字号），右两列刚好放下，剩下给阶名；英文长词也不撑出窗
static func _route_widths(rows: Array) -> Array[int]:
	var avail := HONOR_AVAIL
	var mid := 0.0
	var right := 0.0
	for row in rows:
		mid = maxf(mid, Glossary.est_width(String(row[1]), SUB_SIZE))
		right = maxf(right, Glossary.est_width(String(row[2]), SUB_SIZE))
	var b := ceili(mid) + 8
	var c := ceili(right)
	return [maxi(80, avail - b - c), b, c] as Array[int]


## 三种遭遇共用地图标记；军功跟随成长配置。
static func honor_rewards(growth: GrowthProfile) -> String:
	var cells := ""
	for kind in [&"battle", &"elite", &"core"]:
		var label := UiText.t("tip.honor_normal") if kind == &"battle" else UiText.t("node.short." + String(kind))
		var icon_path := "res://assets/nodes/%s.png" % kind
		cells += "[cell expand=1 bg=#302a27 padding=3,3,3,3][center][img=20]%s[/img] [font_size=%d]%s[/font_size] [b][color=@val]+%d[/color][/b][/center][/cell]" % [icon_path, SUB_SIZE, label, growth.honor_for(kind)]
	var width := floori((Glossary.TIP_WIDTH - Glossary.COL_SLACK) * Glossary.text_scale / 3.0) - 8
	for i in 3:
		cells += "[cell][font_size=1][img=%dx1]%s[/img][/font_size][/cell]" % [width, Glossary.SPACER]
	return "[center][font_size=%d][color=%s]%s[/color][/font_size][/center][table=3]%s[/table]" % [SUB_SIZE, POT_TITLE, UiText.t("tip.honor_rewards"), cells]


static func honor_badge(inst: ItemInstance, rank: int, size: int) -> String:
	var suffix := "@s%d" % rank if rank > 0 else ""
	var path := "res://assets/items/%s%s.png" % [inst.def.id, suffix]
	return "[img=%d]%s[/img] " % [size, path] if ResourceLoader.exists(path) else ""


## 这条规则每次出手花多少耐力（面板数或属性值）
static func _stamina_of(rule: AbilityRule, stats: StatSet) -> float:
	var total := 0.0
	for c in rule.costs:
		var rc := c as ResourceCost
		if rc == null or rc.resource_key != BattleStats.RES_STAMINA:
			continue
		if rc.amount_stat != &"" and stats != null and stats.has(rc.amount_stat):
			total += StatMath.to_float(stats.total_of(rc.amount_stat))
		else:
			total += rc.amount
	return total


## 108：附加规则的来源给人看 —— `faith:<id>` 写神名，道具 id 写道具名（在棋盘上找得到就用它的名字，否则原词）
static func origin_name(origin: StringName, board: GridInventory = null) -> String:
	var fid := FaithTags.id_of_tag(origin)
	if fid != &"":
		var god: FaithDef = FaithDef.load_all().get(fid, null)
		return Names.of(god) if god != null else String(fid)
	if board != null:
		for inst in board.items():
			var item := inst as ItemInstance
			if item.def != null and item.def.id == origin:
				return Names.of(item.def)
	if Charms.IDS.has(origin):     # CHARM-01：空白符抄来的字
		return Names.of(item_def(origin))
	return String(origin)


static func rarity_name(rarity: int) -> String:
	return UiText.t("tip.rarity_%d" % clampi(rarity, 0, RARITY_NAMES.size() - 1))     # 221 F1：中文同 RARITY_NAMES


## 这件道具所在的编译结果：在 [param board] 上就编整块棋盘；否则单独编一遍（放在一块刚好装下它的棋盘上，副本是那块棋盘上唯一的一件）
## P04：编译结果里的参战件（虚拟拳头不算）；没有编译结果 = 空（[BuildTip] 按棋盘推）
static func _fighters_in(spec: CombatantSpec, board: GridInventory) -> Array[int]:
	var out: Array[int] = []
	if spec == null or board == null:
		return out
	for it in spec.items:
		if it.source_uid != ItemInstance.NONE and board.has_item(it.source_uid):
			out.append(it.source_uid)
	return out


## P04：这块棋盘的有效信仰（神 ID）；没有棋盘 / 没信仰 = 空
static func _faith_id_of(board: GridInventory) -> StringName:
	return FaithTags.id_of_tag(FaithState.board_tag(board)) if board != null else &""


static func spec_for(inst: ItemInstance, board: GridInventory) -> CombatantSpec:
	var wild := is_wild_on(inst, board)
	if inst == null or inst.def == null or BattleCompiler.profile_of(inst.def, wild) == null:
		return null
	if board != null and board.has_item(inst.uid) and not Cursed.quiet(board, inst):     # CURSE-01：不出手的，照单独摆着时写
		if player_spec_probe.is_valid():
			var player := player_spec_probe.call(board) as CombatantSpec
			if player != null:
				return player
		var inp := CompileInput.new()
		inp.wild = wild
		inp.faith = FaithState.board_tag(board)     # 信仰重构 A：玩家棋盘读记着的选择，敌人棋盘读组装结果
		var spec := BattleCompiler.compile(board, inp)
		EnemyKit.scale_damage(spec, {}, float(board.get_meta(EnemyKit.HIT_META, 1.0)))     # FOE-EVEN-01
		if board.has_meta(EnemyKit.FOE_META):
			EnemyKit.scale_main_damage(spec, board.get_meta(EnemyKit.FOE_META))
		return spec
	return _solo_spec(inst, wild, true)


## 单独编一件。[param changed] = 连后来加上的一起算：不看摆法的词条、冲孔（要看摆法的那几条单独摆着不算成立）
static func _solo_spec(inst: ItemInstance, wild: bool, changed := false) -> CombatantSpec:
	var size := inst.def.shape.size_rotated(0) if inst.def.shape != null else Vector2i.ONE
	var scratch := GridInventory.new(size, 0, false)
	var copy := ItemInstance.create(inst.def, 0)
	copy.set_quality(inst.quality())     # 279 补充二：副本带着品质，句子与伤害才是最终值
	if inst.state.has(ItemInstance.QUALITY_V_KEY):
		copy.state[ItemInstance.QUALITY_V_KEY] = inst.state[ItemInstance.QUALITY_V_KEY]     # P05-2：新品质不加数，副本也不加
	if changed:
		AffixTip.copy_always(inst, copy)
	if not scratch.place(copy, Vector2i.ZERO, 0):
		return null
	var input := CompileInput.new()
	input.wild = wild
	return BattleCompiler.compile(scratch, input)


## 212：这件在魔兽 / 机关的棋盘上（[constant EnemyKit.WILD_META]）
static func is_wild_on(inst: ItemInstance, board: GridInventory) -> bool:
	return inst != null and board != null and bool(board.get_meta(EnemyKit.WILD_META, false)) and board.has_item(inst.uid)


## 这件道具现在的编译结果（一件）
static func compiled_for(inst: ItemInstance, board: GridInventory) -> CompiledItem:
	var spec := spec_for(inst, board)
	if spec == null or spec.items.is_empty():
		return null
	var mine := spec.item_of(inst.uid)
	return mine if mine != null else spec.items[0]


## 096：标签给人看（数据里的名字，按当前语言）
## 193 补充三：标签图标的边长（和献祭栏一样，[constant FaithTooltip.ICON_SIZE]）
const TAG_ICON_SIZE := FaithTooltip.ICON_SIZE
## 星轨元素单独占一行，画得比标签大（作者 12-25）
const ELEMENT_ICON_SIZE := 46


## 193 补充三（作者定）：副行的标签画成图标 —— 有图的 `[url=term:tag:<id>][img]…[/img][/url]`（钉住后停上去开子窗写名字），
## 没图的退回文字名，图标之间一个空格
static func tag_icons(tags: Array) -> String:
	var parts: Array[String] = []
	for t in tags:
		var id := StringName(String(t))
		var path := TagRegistry.icon_path(id)
		if path != "":
			parts.append("[url=term:tag:%s][img=%d]%s[/img][/url]" % [id, TAG_ICON_SIZE, path])
		else:
			parts.append("[color=@tip_meta]%s[/color]" % Glossary.tag_name(id))
	return " ".join(parts)


## 193 补充三：画成图标的标签各一条词条 `tag:<id>`：名字 + 登记了说明、要弹词条的给说明，否则空（子窗只写名字）
static func tag_icon_terms(tags: Array) -> Dictionary:
	var out := {}
	for t in tags:
		var id := StringName(String(t))
		if TagRegistry.icon_path(id) == "":
			continue
		var text := TagRegistry.describe(id) if TagRegistry.tip_of(id) else ""
		out["tag:%s" % id] = {"name": Glossary.tag_name(id), "text": text, "style": "term"}
	return out


static func _names(tags: Array) -> Array[String]:
	var out: Array[String] = []
	for t in tags:
		out.append(Glossary.tag_name(t))
	return out




static func _type_name(obj: Object) -> String:
	return String(ContentSchema.registry_name_of(obj)) if obj != null else "?"
