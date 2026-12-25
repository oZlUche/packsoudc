## GARDENER-02 园丁的种子（docs/plans/2026-12-18-gardener.md「留种」）：一份种子占一格，不堆叠，只在本趟有用。
## 装在包里每花一步长一步，长满 3 + 原作物格数步就原地长回那件作物；放不下就熟着等，腾出地方再长回。
## 种子是 [constant SEED] 这一件，种的是什么、还差几步都写在它的 [member ItemInstance.state] 里
class_name GardenerSeeds
extends RefCounted

const RoleRules := preload("res://core/run/role_rules.gd")
const SEED := &"gardener_seed"
const CROP := "crop"
const LEFT := "left"
## 比原作物格数多几步
const EXTRA_STEPS := 3


static func is_seed(inst: ItemInstance) -> bool:
	return inst != null and inst.def != null and inst.def.id == SEED and inst.state.has(CROP)


static func crop_of(inst: ItemInstance) -> StringName:
	return StringName(String(inst.state.get(CROP, ""))) if is_seed(inst) else &""


## 还差几步（0 = 熟了，等地方）
static func left_of(inst: ItemInstance) -> int:
	return maxi(0, int(inst.state.get(LEFT, 0)))


static func steps_for(def: ItemDef) -> int:
	return EXTRA_STEPS + def.cell_count()


## 悬浮窗那一行：还差几步；熟了写在等地方
static func tip_line(run: RunState, inst: ItemInstance) -> String:
	var crop := Names.of(run.items.get_def(crop_of(inst)))
	return UiText.t("garden.seed_left") % [left_of(inst), crop] if left_of(inst) > 0 else UiText.t("garden.seed_ripe") % crop


static func make(run: RunState, crop: StringName) -> ItemInstance:
	var def := run.items.get_def(SEED)
	var from := run.items.get_def(crop)
	if def == null or from == null:
		return null
	var inst := ItemInstance.create(def)
	inst.state[CROP] = String(crop)
	inst.state[LEFT] = steps_for(from)
	inst.state[Names.OWN_NAME] = {"zh": Names.of(from, "zh") + "种子", "en": Names.of(from, "en") + " Seed"}
	return inst


## 用掉了一件完整作物（生吃、下锅、亲手移栽）：有【留种】就在脚下多一份同种种子。返回给的那份
static func save_from(run: RunState, def: ItemDef) -> ItemInstance:
	if RoleRules.rank(run, "saveseed") <= 0 or run.character_id != GardenerForage.CHARACTER or not GardenerForage.is_crop(run.items, def.id):
		return null
	var inst := make(run, def.id)
	hand_over(run, inst)
	return inst


## 落到脚下，弹「获得」
static func hand_over(run: RunState, inst: ItemInstance) -> void:
	if inst == null or run.storage == null:
		return
	run.record_source(inst, "garden")
	run.storage.admit(inst)
	var lv := LevelModule.of(run)
	if lv != null:
		lv.note_gift(inst, true)


## 包里的种子，按位置从上到下、从左到右
static func packed(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if run == null or run.board == null:
		return out
	for it: ItemInstance in run.board.items():
		if is_seed(it):
			out.append(it)
	out.sort_custom(func(a: ItemInstance, b: ItemInstance) -> bool:
		return a.origin.y < b.origin.y if a.origin.y != b.origin.y else a.origin.x < b.origin.x)
	return out


## 包里还在长的种子各走 [param n] 步，熟了的就地长回
static func grow(run: RunState, n: int) -> Array[ItemInstance]:
	for it in packed(run):
		it.state[LEFT] = maxi(0, left_of(it) - n)
	return settle(run)


## 熟了的种子长回作物：先盖住自己那一格的摆法（四个朝向），再找别的空位；都不行就留着。返回长回来的几件
static func settle(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	for it in packed(run):
		if left_of(it) > 0:
			continue
		var def := run.items.get_def(crop_of(it))
		if def == null or _spot(run.board, def, it).is_empty():
			continue
		var crop := ItemInstance.create(def)
		run.board.begin_batch()
		var home := BoardStack.lift(run.board, it)
		var ok := BoardStack.land(run.board, home, crop, _over(def, it))     # 种子叠着的话，拿起来才看得见它压着什么
		if not ok:
			BoardStack.undo_lift(run.board, home)
		run.board.end_batch()
		if ok:
			run.record_source(crop, "garden")
			out.append(crop)
	return out


## 盖住种子那一格的摆法：[原点, 朝向]
static func _over(def: ItemDef, seed_: ItemInstance) -> Array:
	var out := []
	for rot in 4:
		for c in def.cells_rotated(rot):
			out.append([seed_.origin - c, rot])
	return out


static func _spot(board: GridInventory, def: ItemDef, seed_: ItemInstance) -> Dictionary:
	if board.vow != null and board.vow.has_twin(board, def, seed_.uid):
		return {}     # 一样一件：包里已经有这种作物，先留着种子
	for s: Array in _over(def, seed_):
		if board.can_place_def(def, s[0], int(s[1]), seed_.uid):
			return {"origin": s[0], "rotation": s[1]}
	var fit := board.find_first_fit(def, true, seed_.uid)
	return fit if fit["found"] else {}
