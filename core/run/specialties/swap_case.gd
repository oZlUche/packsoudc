## FACTION-02：采种人和标本研究共用的一段 —— 借一只箱子，封进本局得到的一件，成功带出时可以原样保留，也可以换成同档的另一种。
## 封进去以后随时能改主意（点箱子），撤离那一刻按最后选的兑。能封什么、能换成什么由各方自己说。
class_name SwapCaseEffect
extends SpecialtyEffect

## 换成哪一种（[member SpecialtyModule.data] 的键）；没有 = 原样
const SWAP := "swap"
## 能换成的几种，封的时候定下来
const CHOICES := "choices"
## 出发时就带着的，不算本局得到
const BROUGHT: Array[String] = ["departure", "warehouse", "preset", "character", "return", "loan", "supply", "layout", "parcel", "trial"]


## 收不收这一种（子类重写）
func accepts(_def: ItemDef) -> bool:
	return false


## 能换成哪几种（子类重写）；空 = 没有可换的，也就不收
func choices_for(_run: RunState, _inst: ItemInstance) -> Array[StringName]:
	return []


## 棋盘上借来的那一只（丢在地上的不算）
func case_of(run: RunState) -> ItemInstance:
	if run != null and run.board != null:
		for inst: ItemInstance in run.board.items():
			if inst.def.id == loan() and LoanCase.is_loan(inst):
				return inst
	return null


## 封得了：本局得到、已经付过钱、没锁没固定没碎的单件
func fits(run: RunState, inst: ItemInstance) -> bool:
	if inst == null or inst.def == null or run.board.get_item(inst.uid) != inst or not accepts(inst.def):
		return false
	if BROUGHT.has(String((run.item_sources.get(str(inst.uid), {}) as Dictionary).get("source", ""))):
		return false
	return inst.stack_count() == 1 and not ItemValue.damaged(inst) and not inst.is_issued() and not inst.is_pinned() \
		and not inst.is_locked_by_player() and not run.board.keeps(inst.uid) and not run._merchant_owns(inst.uid)


func actions(m: SpecialtyModule, inst: ItemInstance) -> Array[Dictionary]:
	var run := m.run()
	var box := case_of(run)
	var out: Array[Dictionary] = []
	if box == null:
		return out
	if inst == box and LoanCase.is_filled(box):
		var now := StringName(String(m.data.get(SWAP, "")))
		if now != &"":
			out.append({"id": &"spec_keep", "label": UiText.t("spec.keep_same"), "why": "", "run": func() -> String: return choose(m, &"")})
		for id in m.data.get(CHOICES, []):
			var def := run.items.get_def(StringName(String(id)))
			if def != null and def.id != now:
				out.append({"id": StringName("spec_swap_%s" % def.id), "label": UiText.t("spec.swap_to") % Names.of(def), "why": "",
					"run": func() -> String: return choose(m, def.id)})
	elif not LoanCase.is_filled(box) and fits(run, inst) and not choices_for(run, inst).is_empty():
		out.append({"id": &"spec_seal", "label": UiText.t("spec.seal") % Names.of(box.def), "why": "", "run": func() -> String: return seal(m, inst)})
	return out


func seal(m: SpecialtyModule, inst: ItemInstance) -> String:
	var run := m.run()
	var box := case_of(run)
	if box == null or not fits(run, inst):
		return ""
	var ids := choices_for(run, inst)
	if ids.is_empty() or not LoanCase.fill(box, [inst] as Array[ItemInstance], run.board):
		return ""
	m.data[CHOICES] = ids.map(func(id: StringName) -> String: return String(id))
	m.data.erase(SWAP)
	run.refresh_encumbrance()
	m.updated.emit()
	return UiText.t("spec.sealed") % Names.of(inst.def)


## 带出时换成 [param id]（空 = 原样）。只认封的时候定下的那几种
func choose(m: SpecialtyModule, id: StringName) -> String:
	if id == &"":
		m.data.erase(SWAP)
	elif (m.data.get(CHOICES, []) as Array).has(String(id)):
		m.data[SWAP] = String(id)
	else:
		return ""
	m.updated.emit()
	return choice_line(m)


func choice_line(m: SpecialtyModule) -> String:
	var def := m.run().items.get_def(StringName(String(m.data.get(SWAP, "")))) if m.data.has(SWAP) else null
	return UiText.t("spec.will_swap") % Names.of(def) if def != null else UiText.t("spec.will_keep")


func tip(m: SpecialtyModule, inst: ItemInstance) -> String:
	var line := super(m, inst)
	return line + "\n" + choice_line(m) if line != "" else ""


## 换成的那一件沿用原编号和磨损；来源账接着原来那件
func redeem(run: RunState, box: ItemInstance) -> Array[ItemInstance]:
	var out := super(run, box)
	var m := SpecialtyModule.of(run)
	if m == null or not m.data.has(SWAP):
		return out
	var def := run.items.get_def(StringName(String(m.data[SWAP])))
	for it in out:
		if def != null and def.rarity == it.def.rarity:
			it.def = def
	return out
