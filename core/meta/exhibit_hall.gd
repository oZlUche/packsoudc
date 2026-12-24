## ENVOY-02（docs/plans/2026-12-23-camp-facilities.md 第五节）：借展厅，边境使团 50 声望。
## 押一件自己的史诗以上装备，换一件展品试用一趟：武器换武器，甲换甲，三选一。
##
## - 押着的那件一直在仓库里，只多一个记号（[constant ItemInstance.PLEDGED_KEY]）：不能带、卖、拆、加工。趟次一结束摘掉记号，别的一个字段都不动。
## - 展品出发时才做出来，记成 [constant LoanCase.EXHIBIT]：不能卖、托付、加工、丢，结束收回，不进遗失包裹，弄丢不赔。
## - 两类各三件，头一次看就抽好记下：换押的那件、关窗、读档都是同一批，打完一局才换（[constant LogisticsDeals.RETURNS]）。
##
## 状态记在 [member CommissionBook.perks]，没看过、没借过就没有这几键
class_name ExhibitHall
extends RefCounted

const Vault := preload("res://core/meta/collector_vault.gd")
const FACTION := &"envoy"
const EFFECT := &"exhibit_hall"
const KEY := "exhibit"
## 这一趟摆出来的两类各三件：{"at": 第几次回营, "0": [id], "1": [id]}
const SHOWN := "exhibit_shown"
const PICKS := 3
const EPIC := 3
const LEGENDARY := 4
## [method GridTidy.kind_of] 的前两类：武器、防具
const KINDS: Array[int] = [0, 1]


static func open(meta: MetaState) -> bool:
	return meta != null and Commissions.has_effect(meta.commissions, Commissions.faction(FACTION), EFFECT)


## 这件能不能押：空串 = 能
static func pledge_why(meta: MetaState, inst: ItemInstance) -> String:
	if meta == null or inst == null or inst.def == null or meta.warehouse.get_item(inst.uid) != inst:
		return UiText.t("refresh.no_item")
	var d := inst.def
	if int(d.rarity) < EPIC or d.is_bag or not KINDS.has(GridTidy.kind_of(d)) or d.is_unique() or d.is_ticket() or d.is_token() \
			or d.is_commission() or d.is_keepsake() or d.is_signature() or inst.is_issued() or inst.is_loan() or inst.stack_count() > 1:
		return UiText.t("exhibit.not_this")
	if inst.is_locked_by_player():
		return UiText.t("fill.locked")
	return UiText.t("refresh.broken") if inst.is_broken() or ItemValue.damaged(inst) else ""


## 仓库里能押的，好的在前
static func pledgeable(meta: MetaState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if meta != null:
		for inst: ItemInstance in meta.warehouse.items():
			if pledge_why(meta, inst) == "":
				out.append(inst)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.uid < b.uid if a.def.rarity == b.def.rarity else a.def.rarity > b.def.rarity)
	return out


## 能当展品的：和宝库同一份常规来源，史诗加传说
static func pool(items: ItemDatabase, kind: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if items == null:
		return out
	for rarity: int in [EPIC, LEGENDARY]:
		for id in Vault.pool(items, rarity):
			var d := items.get_def(id)
			if GridTidy.kind_of(d) == kind and not d.is_blessed() and not d.is_unique():
				out.append(id)
	Ids.sort(out)
	return out


## 这一趟的三件
static func offers(meta: MetaState, items: ItemDatabase, kind: int) -> Array[StringName]:
	var out: Array[StringName] = []
	if meta == null or not KINDS.has(kind):
		return out
	var perks := meta.commissions.perks
	var at := int(perks.get(LogisticsDeals.RETURNS, 0))
	var kept: Dictionary = perks.get(SHOWN, {})
	if int(kept.get("at", -1)) != at:
		kept = {"at": at}
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for k in KINDS:
			kept[str(k)] = Vault.draw(items, pool(items, k), PICKS, rng)
		perks[SHOWN] = kept     # 摆出来就记下：读档、关窗、换押的那件都不重抽
		meta.changed.emit()
	for id in kept.get(str(kind), []):
		if items.get_def(StringName(String(id))) != null:
			out.append(StringName(String(id)))
	return out


static func _row(meta: MetaState) -> Dictionary:
	return meta.commissions.perks.get(KEY, {}) as Dictionary if meta != null else {}


## 借着的那件展品（没借 = 空）
static func borrowed(meta: MetaState) -> StringName:
	return StringName(String(_row(meta).get("pick", "")))


static func pledged(meta: MetaState) -> ItemInstance:
	return meta.warehouse.get_item(int(_row(meta).get("uid", ItemInstance.NONE))) if not _row(meta).is_empty() else null


## 押 [param uid] 借 [param pick]。返回做不成的原因，空串 = 借到了
static func borrow(meta: MetaState, items: ItemDatabase, uid: int, pick: StringName) -> String:
	if not open(meta) or borrowed(meta) != &"":
		return UiText.t("exhibit.taken")
	var inst := meta.warehouse.get_item(uid)
	var why := pledge_why(meta, inst)
	if why != "":
		return why
	if not offers(meta, items, GridTidy.kind_of(inst.def)).has(pick):
		return UiText.t("exhibit.taken")
	inst.state[ItemInstance.PLEDGED_KEY] = true
	meta.commissions.perks[KEY] = {"uid": uid, "pick": String(pick)}
	meta.changed.emit()
	return ""


## 退掉（还没出发）或一趟打完：摘掉记号，展品收回。没借过什么都不动
static func release(meta: MetaState) -> void:
	if meta == null:
		return
	for inst: ItemInstance in meta.warehouse.items():
		inst.state.erase(ItemInstance.PLEDGED_KEY)
	if meta.commissions.perks.erase(KEY):
		meta.changed.emit()


## 出发时带上了：这一局结束才收回
static func depart(meta: MetaState, run_id: String) -> void:
	if borrowed(meta) != &"":
		_row(meta)["run"] = run_id


## 正带在外面（营地里退不了）
static func is_out(meta: MetaState) -> bool:
	return _row(meta).has("run")


## 读档对账：押的那件不在了就收回；没借就摘掉残留的记号
static func reconcile(meta: MetaState) -> void:
	if _row(meta).is_empty() or pledged(meta) == null:
		release(meta)
	else:
		pledged(meta).state[ItemInstance.PLEDGED_KEY] = true


static func make(meta: MetaState, items: ItemDatabase) -> ItemInstance:
	var def := items.get_def(borrowed(meta)) if items != null and borrowed(meta) != &"" else null
	if def == null:
		return null
	var inst := LoanCase.make(def, meta.allocate_uid())
	inst.state[ItemInstance.ISSUED_KEY] = LoanCase.EXHIBIT
	return inst
