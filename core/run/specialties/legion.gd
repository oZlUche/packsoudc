## 后勤部队 · 随队工匠：途中随时把背包里同种的普通材料打成一捆，一捆占 2 格，件数、捆数都不限。
## 重量不减；捆着的不能卖、不能用，随时能拆开，撤离时自动原样还原。战败随捆一起丢
extends SpecialtyEffect

const BOX := &"legion_toolbox"
const CELLS := 2


func text_values() -> Dictionary:
	return {"cells": CELLS}


static func is_bundle(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.id == BOX and LoanCase.is_loan(inst) and LoanCase.is_filled(inst)


## 捆得了的：普通材料（独一的、信物、委托物、封装的、金银都不算），没锁、没付钱的不算
static func fits(run: RunState, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or run.board.get_item(inst.uid) != inst or not inst.def.has_tag(&"material"):
		return false
	var d := inst.def
	if d.is_bag or d.stackable or d.is_unique() or d.is_ticket() or d.is_token() or d.is_commission() or d.is_signature() or d.is_keepsake() or d.is_sealed() or d.is_bullion():
		return false
	return inst.stack_count() == 1 and not inst.is_issued() and not inst.is_pinned() and not inst.is_locked_by_player() \
		and not run.board.keeps(inst.uid) and not run._merchant_owns(inst.uid)


## 背包里同种的全部，点着的这一件打头
static func batch(run: RunState, inst: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not fits(run, inst):
		return out
	out.append(inst)
	for other: ItemInstance in run.board.items():
		if other != inst and other.def == inst.def and fits(run, other):
			out.append(other)
	return out


## 已经捆着同一种材料的那一捆
static func bundle_of(run: RunState, def: ItemDef) -> ItemInstance:
	for inst: ItemInstance in run.board.items():
		if is_bundle(inst) and LoanCase.members(inst, run.items).any(func(i: ItemInstance) -> bool: return i.def == def):
			return inst
	return null


func actions(m: SpecialtyModule, inst: ItemInstance) -> Array[Dictionary]:
	var run := m.run()
	if is_bundle(inst):
		return [{"id": &"spec_unpack", "label": UiText.t("spec.unpack"), "why": "", "run": func() -> String: return unpack(m, inst)}]
	var group := batch(run, inst)
	if group.is_empty():
		return []
	if bundle_of(run, inst.def) != null:
		return [{"id": &"spec_pack", "label": UiText.t("spec.pack_more") % group.size(), "why": "", "run": func() -> String: return pack(m, inst)}]
	if group.size() < 2:
		return []
	return [{"id": &"spec_pack", "label": UiText.t("spec.pack") % group.size(), "why": "", "run": func() -> String: return pack(m, inst)}]


## 并进同种的那一捆；还没有就新打一捆，优先放在点着的这件原来的位置
func pack(m: SpecialtyModule, inst: ItemInstance) -> String:
	var run := m.run()
	var group := batch(run, inst)
	if group.is_empty():
		return ""
	var box := bundle_of(run, inst.def)
	if box == null:
		if group.size() < 2:
			return ""
		box = LoanCase.make(run.items.get_def(BOX))
		if not _swap_in(run, group, box):
			return UiText.t("spec.pack_full")
	elif not LoanCase.fill(box, group, run.board):
		return ""
	run.refresh_encumbrance()
	m.updated.emit()
	return UiText.t("spec.packed") % [Names.of(inst.def), group.size()]


## 材料腾出来的地方摆下 [param box] 并装好；摆不下就全部放回原位，返回 false
static func _swap_in(run: RunState, group: Array[ItemInstance], box: ItemInstance) -> bool:
	var spots := group.map(func(i: ItemInstance) -> Array: return [i, i.origin, i.rotation])
	run.board.begin_batch()
	for i in group:
		run.board.remove(i.uid)
	var ok := run.board.place(box, spots[0][1], 0) or run.board.place(box, spots[0][1], 1) or run.board.try_add(box, true)
	if ok:
		LoanCase.pack(box, group)
		box.state[LoanCase.KEY]["weight"] -= ItemWeight.of(box.def)     # 捆本身不添重（至少两件，不会减成负的）
	else:
		for s: Array in spots:
			run.board.put_back(s[0], s[1], s[2])
	run.board.end_batch()
	if ok:
		run.board.touch()
	return ok


## 拆开：捆的位置和空格放得下全部才拆，不然原样不动
func unpack(m: SpecialtyModule, box: ItemInstance) -> String:
	var run := m.run()
	if not is_bundle(box) or run.board.get_item(box.uid) != box:
		return ""
	var at := box.origin
	var rot := box.rotation
	var out := LoanCase.members(box, run.items)
	var placed: Array[ItemInstance] = []
	run.board.begin_batch()
	run.board.remove(box.uid)
	for i in out:
		if not run.board.try_add(i, true):
			break
		placed.append(i)
	var ok := placed.size() == out.size()
	if not ok:
		for i in placed:
			run.board.remove(i.uid)
		run.board.put_back(box, at, rot)
	run.board.end_batch()
	if not ok:
		return UiText.t("spec.unpack_full")
	run.refresh_encumbrance()
	m.updated.emit()
	return UiText.t("spec.unpacked") % [Names.of(out[0].def), out.size()]
