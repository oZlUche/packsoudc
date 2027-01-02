## FACTION-01：一项阵营专精做什么。**一方一个文件**：`core/run/specialties/<阵营 id>.gd`，阵营数据里挂一个 `effect` = `specialty` 的声望节点
## （名字、说明、几声望能试用都在节点的 `value` 里），入口、存档、借箱子、结算都不用改。
##
## 本类**没有状态**：一局里要记的都写进 [member SpecialtySlot.data]（跟局内存档走），别存在自己身上。
##
## 出征页问：[method picks] / [method why]；局内问：[method start]（开局一次）、
## [method wire]（开局与读档各一次，接信号）、[method on_moved]、[method on_search]、[method rows]、[method actions]；结算问：[method extra_of]。
##
## [param ctx]（出征页给的）：`{"graph": 这张图的预览（可能是 null）, "rules": 节点规则, "board": 出征的棋盘, "from": 挑的出生点（-1 = 没挑）,
## "faith": 选的神（空 = 不奉神）, "meta": 局外存档, "chapter": 图, "enemies": 敌人库, "scale": 规模}`
class_name SpecialtyEffect
extends RefCounted


#region 出征页
## 选了这一项还要再挑哪一种（空 = 不用挑）
func picks() -> Array[StringName]:
	return []


## 要挑的那几样跟着图走的（追迹者：这张图上有哪些野兽）改这里
func picks_in(_ctx: Dictionary) -> Array[StringName]:
	return picks()


## 要不要挑一种才能带（挑不出来 = 灰着、写原因）
func asks_pick() -> bool:
	return not picks().is_empty()


func pick_label(_pick: StringName) -> String:
	return ""


## 说明里 `{…}` 填的数（数据里不写死数字）
func text_values() -> Dictionary:
	return {}


## 现在不能选的原因（空串 = 能选）。[param pick] 是 [method picks] 里的一种，没有就是空
func why(_ctx: Dictionary, _pick: StringName) -> String:
	return ""


## 这张图上根本用不着，出征页就不列（FACTION-02）
func hidden(_ctx: Dictionary) -> bool:
	return false
#endregion


#region 局内
## 开局站上出生点之后叫一次。做不成返回原因（这一局就不出发，试用也不扣）
func start(_m: SpecialtySlot) -> String:
	return ""


## 开局与读档各一次，**必须幂等**：要另外接的信号在这里接
func wire(_m: SpecialtySlot) -> void:
	pass


func on_moved(_m: SpecialtySlot, _node: MapNode) -> void:
	pass


func on_search(_m: SpecialtySlot, _node: MapNode, _session: SearchSession) -> void:
	pass


## 进了一家局内商店
func on_shop(_m: SpecialtySlot, _session: ShopSession) -> void:
	pass


## 打赢了、尸体还没交出去
func on_loot(_m: SpecialtySlot, _node: MapNode, _corpse: GridInventory) -> void:
	pass


## 地图左上「状态」里的行 `{"name", "side", "def": 悬浮的字}`
func rows(_m: SpecialtySlot) -> Array[Dictionary]:
	return []


## 棋盘上这一件的悬浮窗另加的按钮：`{"id", "label", "why": 灰着的原因（空 = 能点）, "run": Callable() -> String（做完说的话）}`
func actions(_m: SpecialtySlot, _inst: ItemInstance) -> Array[Dictionary]:
	return []


## 站在开着的神坛上另加的操作（FACTION-02，[method AltarModule.actions] 来问）
func altar_perks(_m: SpecialtySlot) -> Array[FaithPerk]:
	return []


## 悬浮窗里另写的一句
func tip(_m: SpecialtySlot, inst: ItemInstance) -> String:
	return SpecialtyEffect.case_line(_m, inst)
#endregion


#region 结算
## 撤离时因为带出 [param _inst] 每个多得一件什么（null = 没有）
func extra_of(_m: SpecialtySlot, _inst: ItemInstance) -> ItemDef:
	return null
#endregion


## 是不是途中捡到的（搜索、战利品、地上；买来的、带来的不算）
static func found(run: RunState, inst: ItemInstance) -> bool:
	return KitModule.SEAL_FROM.has(String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", "")))


## 状态里那一行：现在撤离多得几件（没有就不写）
static func extra_rows(m: SpecialtySlot, faction: StringName) -> Array[Dictionary]:
	var n := SpecialtyModule.extras(m.run(), m).size()
	if n <= 0:
		return []
	return [{"name": Specialties.name_of(Commissions.faction(faction)), "side": UiText.t("spec.extra_side") % n, "def": null}]


## 箱子里封着什么那一句：「铁锭 ×3」
static func case_line(m: SpecialtySlot, inst: ItemInstance) -> String:
	if m == null or m.run() == null or not LoanCase.is_filled(inst):
		return ""
	var names := {}
	for it in LoanCase.members(inst, m.run().items):
		var n := Names.of(it.def)
		names[n] = int(names.get(n, 0)) + it.stack_count()
	var parts: PackedStringArray = []
	for n in names:
		parts.append("%s ×%d" % [n, names[n]])
	return UiText.t("spec.case_holds") % UiText.t("spec.comma").join(parts)
