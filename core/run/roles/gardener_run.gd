## 园丁在一局里的专属部分（报告 478）：牌在 [GardenerCards]，田地、种子、野炊的账在 [GardenModule]，就地取材在 [GardenerForage]，
## 这里只管什么时候叫它们。战斗里的那一半是 [GardenerBattle]
class_name GardenerRun
extends RoleRun


func card_art() -> String:
	return "level/card_next_search"


## 苗圃流水号随局外档保存。正常播种（含默认作物）是第一笔，收空以后仍然解锁
func unlocked(flow: GameFlow) -> bool:
	return flow.facility_open(&"nursery") and flow.meta.nursery.seq > 0


func installed(run: RunState) -> void:
	GardenerCards.attach(run)


## 【复种】：头一次定方向
func card_chosen(run: RunState, card_id: StringName, direction: int) -> void:
	if card_id == GardenModule.RESOW_CARD:
		GardenModule.of(run).choose_resow(direction)


func card_note(run: RunState, card_id: StringName) -> String:
	var now := GardenerCards.now_text(run, card_id)
	return GardenModule.now_line(run, card_id) + (" " + now if now != "" else "")


func compile(run: RunState, spec: CombatantSpec) -> void:
	GardenerCards.compile(run, spec)
	var garden := GardenModule.of(run)
	if garden != null:
		garden.finish(spec)     # 料理的回血和特别搭配


## 【细嚼慢咽】的护甲用掉了
func fight_started(run: RunState, _me: CombatantSpec, _type: StringName) -> void:
	GardenerCards.consume(run)


## 【篱笆】【轻装采收】
func weight_relief(run: RunState, rules: Array) -> int:
	return GardenerCards.weight_relief(run.board, rules) if run.board != null else 0


func search_opened(run: RunState, session: SearchSession) -> void:
	if session.kind == SearchSession.KIND_SEARCH and not session.detached:
		session.role_owner = weakref(run)


## 【辨草】
func tilt_search(run: RunState, ids: Array[StringName], weights: Array[float], ordinary: bool) -> void:
	if ordinary:
		GardenerCards.adjust(run, ids, weights)


## 就地取材，再是【顺手采摘】【百草识】
func searched(run: RunState, session: SearchSession, result: Dictionary) -> void:
	GardenerCards.after_search(session, run, result, GardenerForage.apply(session, run, result))


## 【细嚼慢咽】【饭后赶路】
func ate(run: RunState) -> int:
	return GardenerCards.on_eat(run)


## 【饭后赶路】
func steps_refunded(run: RunState) -> int:
	return GardenerCards.refund(run)


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"thorn_seed"
