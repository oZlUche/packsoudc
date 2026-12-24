## 230（作者 19:01 选「两者都要」）：道具的**操作**一处供给 —— 一件东西此刻在哪个容器、哪一屏，就给哪几颗按钮。
## 悬浮窗只管画和点（[HoverTip]），各屏在视图上登记 `actions_for(uid) -> Array[ItemActions.Action]`（[member ContainerView.actions_for]）。
## 顺序 = 默认动作（就是双击做的那件事）→ 搬运 → 锁 → 危险；灰的也给（原因写在 `reason`）。
##
## 这里只放纯数据与通用的几颗（锁定 / 锁定同类、出售 / 出售同类）和排行规则（§2.6），不碰界面
class_name ItemActions
extends RefCounted


## 委托物、只在本趟有用的：不能卖的那一句（字表键）
static func no_sale(def: ItemDef) -> String:
	return "act.run_only" if def.is_run_only() else "act.commission"

## 一颗按钮
class Action extends RefCounted:
	var id: StringName = &""
	var label: String = ""
	var enabled := true
	## 灰着时为什么（按钮的悬浮提示）
	var reason := ""
	## 两步确认（出售、献祭、放到地上……）：第一下变「再点一次」
	var danger := false
	## 成对的两颗（锁定 | 锁定同类、出售 | 出售同类）同一个键，排行时永远在同一行
	var pair: StringName = &""
	var run: Callable = Callable()
	## 251 补充一 §10.1：≥ 0 时按钮右端画「金币 + 这个数」（买的价钱），[member label] 只写动作
	var coin := -1
	## 单件实际报价除以实占格数、基础重量。批量出售无此项。
	var sale_rates := {}


## 造一颗
static func make(id: StringName, label: String, run: Callable, danger: bool = false, pair: StringName = &"") -> Action:
	var a := Action.new()
	a.id = id
	a.label = label
	a.run = run
	a.danger = danger
	a.pair = pair
	return a


## 灰掉一颗（[param why] 写进它的悬浮提示）
static func disable(a: Action, why: String) -> Action:
	a.enabled = false
	a.reason = why
	return a


#region 通用的几颗
## 锁定 / 解锁这一件。[param after] 锁完叫（存档、刷新）
static func lock(inst: ItemInstance, container: ItemContainer, after: Callable = Callable()) -> Action:
	var on := inst.is_locked_by_player()
	if inst.is_bonded():     # ENVOY-02
		return disable(make(&"lock", UiText.t("act.unlock"), Callable(), false, &"lock"), UiText.t("exhibit.pledged" if inst.state.has(ItemInstance.PLEDGED_KEY) else "act.on_loan"))
	if inst.is_prepped() and not inst.is_held():     # TECH-LAB-01：放开给配方留的那件，要点两下
		return make(&"lock", UiText.t("prep.release"), func():
			inst.state.erase(ItemInstance.PREP_KEY)
			_touched(container, after), true, &"lock")
	return make(&"lock", UiText.t("act.unlock" if on else "act.lock"), func():
		inst.set_locked(not on)
		_touched(container, after), false, &"lock")


## 锁定同类 ×n / 解锁同类 ×n：[param container] 里同一个 id 的每一件（230 待定 4：同类 = 同 id）。全锁着时是「解锁同类」
static func lock_same(inst: ItemInstance, container: ItemContainer, after: Callable = Callable()) -> Action:
	var same := same_kind(inst, container).filter(func(i: ItemInstance) -> bool: return not i.is_bonded())
	var all_on := not same.is_empty() and same.all(func(i: ItemInstance) -> bool: return i.is_held())
	return make(&"lock_same", UiText.t("act.unlock_same" if all_on else "act.lock_same") % same.size(), func():
		for i in same:
			(i as ItemInstance).set_locked(not all_on)
		_touched(container, after), false, &"lock")


## 2026-10-22（作者）：不参战 / 参战 —— 战前整备用：用不到的装备不必扔到地上散着，
## 标一下就不参战（东西还在棋盘上，占格照占、能拖、存档照存）；再点一下回来
static func bench(inst: ItemInstance, container: ItemContainer, after: Callable = Callable()) -> Action:
	var on := inst.is_benched()
	return make(&"bench", UiText.t("act.bench_on" if on else "act.bench"), func():
		inst.set_benched(not on)
		_touched(container, after))


## 出售 + 金币 N（[param sell] = `func(uid) -> int` 卖一件，返回得了多少；没卖成 < 0）。锁着的灰。268 复测：价钱走 [member Action.coin]
static func sell(inst: ItemInstance, price: int, do_sell: Callable) -> Action:
	var a := make(&"sell", UiText.t("act.sell"), func(): do_sell.call(inst.uid), true, &"sell")
	a.coin = price
	if inst.def != null and inst.def.is_unique():     # 281：独一的红武不可出售
		return disable(a, UiText.t("act.unique"))
	if inst.def != null and inst.def.is_ticket():     # 285：券不可出售
		return disable(a, UiText.t("act.ticket"))
	if inst.def != null and inst.def.is_commission():     # 336：委托物不可出售
		return disable(a, UiText.t(no_sale(inst.def)))
	if inst.is_loan():     # P07-L1-19：借包本体不卖
		return disable(a, UiText.t("act.loan"))
	if inst.is_locked_by_player():
		return disable(a, UiText.t("act.locked" if inst.is_held() else "prep.held"))
	if inst.def != null:
		a.sale_rates = preload("res://core/inventory/sale_rates.gd").calculate(price, inst.def.cell_count(), ItemWeight.of(inst.def))
	return a


## 出售同类 ×n + 金币 M：[param container] 里同 id 没锁的那几件。265：收藏的种类不成批卖（灰着写「收藏的不成批出售」；单件照卖）
static func sell_same(inst: ItemInstance, container: ItemContainer, price_of: Callable, do_sell: Callable) -> Action:
	var fav := ItemFavorites.has(inst.def.id)
	var same := [] if fav else same_kind(inst, container).filter(func(i: ItemInstance) -> bool: return not i.is_locked_by_player())
	var total := 0
	for i in same:
		total += int(price_of.call(i))
	var a := make(&"sell_same", UiText.t("act.sell_same_fav") if fav else UiText.t("act.sell_same") % same.size(), func():
		for i in same:
			do_sell.call((i as ItemInstance).uid), true, &"sell")
	if not fav and not same.is_empty():
		a.coin = total
	if fav:
		return disable(a, UiText.t("act.fav_no_bulk"))
	if inst.def != null and (inst.def.is_ticket() or inst.def.is_unique() or inst.def.is_commission()):     # 285 测试 11-07：券（和独一的）成批也卖不了 —— 键灰着，不挂价钱
		a.coin = -1
		return disable(a, UiText.t("act.ticket") if inst.def.is_ticket() else (UiText.t(no_sale(inst.def)) if inst.def.is_commission() else UiText.t("act.unique")))
	return disable(a, UiText.t("act.locked" if inst.is_held() else "prep.held")) if same.is_empty() else a


## 255：随身之物的按钮全灰（不参战 / 锁定 / 出售 / 丢到地上 / 献祭 / 进铸炉），理由一句「随身之物」。悬浮窗拿按钮时过一道（[HoverTip]）
static func pinned_guard(inst: ItemInstance, actions: Array) -> Array:
	if inst != null and inst.is_pinned():
		for a in actions:
			disable(a as Action, UiText.t("act.pinned"))
	elif inst != null and inst.is_staked():
		for a in actions:
			disable(a as Action, UiText.t("act.staked"))
	elif FoldedGoods.held(inst):     # BAG-PACK-02：折着的只能展开
		for a in actions:
			if (a as Action).id != &"unfold":
				disable(a as Action, UiText.t("pack.folded_stays"))
	elif inst != null and inst.is_reserved():     # FACTION-01
		for a in actions:
			disable(a as Action, UiText.t("act.reserved"))
	return actions


## 同一个容器里和它同 id 的（含它自己）
static func same_kind(inst: ItemInstance, container: ItemContainer) -> Array:
	var out: Array = []
	if container == null:
		return [inst]
	for i in container.items():
		if (i as ItemInstance).def.id == inst.def.id:
			out.append(i)
	return out


## 锁了 / 解了：容器发一声 changed（视图重画小锁），再叫回调
static func _touched(container: ItemContainer, after: Callable) -> void:
	if container != null:
		container.changed.emit()
	if after.is_valid():
		after.call()
#endregion


#region 排行（§2.6，UI替换美术 19:26）
## 把按钮排成行：两两并排；成对的同一行不拆；单颗后面紧跟一对、或单颗落在最后 → 独占一行；
## 一行两颗时任一颗放不下半宽（[param fits_half] = `func(label) -> bool`）→ 这一行拆成两行。返回 `[[Action], [Action, Action], …]`
static func rows(actions: Array, fits_half: Callable = Callable()) -> Array:
	var out: Array = []
	var i := 0
	while i < actions.size():
		var two := _pair_start(actions, i) or (i + 1 < actions.size() and not _pair_start(actions, i + 1))
		if not two:
			out.append([actions[i]])
			i += 1
			continue
		var a: Action = actions[i]
		var b: Action = actions[i + 1]
		if not fits_half.is_valid() or (bool(fits_half.call(a.label)) and bool(fits_half.call(b.label))):
			out.append([a, b])
		else:
			out.append([a])
			out.append([b])
		i += 2
	return out


## 第 [param j] 颗是不是一对的前一颗（落单的「锁定」不算一对，和别的单颗照样并排）
static func _pair_start(actions: Array, j: int) -> bool:
	if j + 1 >= actions.size():
		return false
	var x: Action = actions[j]
	return x.pair != &"" and x.pair == (actions[j + 1] as Action).pair
#endregion


## STACK-01：叠着的一对换个上下。没叠着 = null；换不了的灰掉、写原因
static func swap_layers(board: GridInventory, uid: int, done: Callable = Callable()) -> Action:
	if not BoardStack.in_stack(board, uid):
		return null
	var act := make(&"stack_swap", UiText.t("stack.swap"), func():
		if BoardStack.swap(board, uid) and done.is_valid():
			done.call())
	var why := BoardStack.swap_why(board, uid)
	if why == "":
		return act
	var up := BoardStack.lower_of(board, uid)
	var next: ItemInstance = board.get_item(uid) if up != null else BoardStack.uppers_of(board, uid)[0]
	var line := UiText.t("stack.why_" + why)
	return disable(act, line % Names.of(next.def) if "%s" in line else line)
