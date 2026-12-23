## 后勤部队 · 随队工匠：借一只占 2 格的工具箱，一局一次把同种普通材料最多 [constant MAX] 件压成货捆，就在工具箱那两格里。
## 重量不减，装好不能取用、不能卖，成功带出才原样还原，战败随箱丢失；箱子空着也占格
extends SpecialtyEffect

const BOX := &"legion_toolbox"
const MAX := 3
const CELLS := 2


func text_values() -> Dictionary:
	return {"cells": CELLS, "max": MAX}


func loan() -> StringName:
	return BOX


## 棋盘上那只还空着的工具箱
static func empty_box(run: RunState) -> ItemInstance:
	if run != null and run.board != null:
		for inst: ItemInstance in run.board.items():
			if inst.def.id == BOX and LoanCase.is_loan(inst) and not LoanCase.is_filled(inst):
				return inst
	return null


## 压得了的：普通材料（独一的、信物、委托物、封装的、金银都不算），没锁、没付钱的不算
static func fits(run: RunState, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or run.board.get_item(inst.uid) != inst or not inst.def.has_tag(&"material"):
		return false
	var d := inst.def
	if d.is_bag or d.stackable or d.is_unique() or d.is_ticket() or d.is_token() or d.is_commission() or d.is_signature() or d.is_keepsake() or d.is_sealed() or d.is_bullion():
		return false
	return inst.stack_count() == 1 and not inst.is_issued() and not inst.is_pinned() and not inst.is_locked_by_player() \
		and not run.board.keeps(inst.uid) and not run._merchant_owns(inst.uid)


## 点着的这一件打头，再凑同种的
static func batch(run: RunState, inst: ItemInstance) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not fits(run, inst):
		return out
	out.append(inst)
	for other: ItemInstance in run.board.items():
		if out.size() < MAX and other != inst and other.def == inst.def and fits(run, other):
			out.append(other)
	return out


func actions(m: SpecialtyModule, inst: ItemInstance) -> Array[Dictionary]:
	var run := m.run()
	var box := empty_box(run)
	if box == null:
		return []
	var group := batch(run, inst)
	if group.is_empty():
		return []
	return [{"id": &"spec_pack", "label": UiText.t("spec.pack") % group.size(), "why": "", "run": func() -> String: return pack(m, inst)}]


func pack(m: SpecialtyModule, inst: ItemInstance) -> String:
	var run := m.run()
	var box := empty_box(run)
	if box == null:
		return ""
	var group := batch(run, inst)
	if group.is_empty() or not LoanCase.fill(box, group, run.board):
		return ""
	m.data["packed"] = group.size()
	run.refresh_encumbrance()
	m.updated.emit()
	return UiText.t("spec.packed") % [Names.of(inst.def), group.size()]
