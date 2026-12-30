## 拾荒者在一局里的专属部分（报告 478）：拆分、打捆、回头捡、废料投射。打捆的格子账在 [code]scavenger_bundle.gd[/code]，
## 弹药在 [code]scrap_ammo.gd[/code]；战斗里的那一半是 [ScavengerBattle]
class_name ScavengerRun
extends RoleRun

const Rules = preload("res://core/run/role_rules.gd")
const Bundle = preload("res://core/run/scavenger_bundle.gd")
const Ammo = preload("res://core/run/scrap_ammo.gd")
const CHARACTER := &"scavenger"
const Transfer := preload("res://core/run/salvage_transfer.gd")
const LAUNCHER_CARD := &"card_scavenger_launcher"
## 拆得动的东西 → 拆出什么
const SALVAGE := {
	&"scrap_sword": [&"metal_clasp", &"link_pin"],
	&"scrap_shield": [&"nail_keg"],
	&"scrap_armor": [&"tanned_leather", &"metal_clasp"],
	&"brass_plating": [&"metal_clasp", &"metal_clasp"],
	&"shortsword": [&"metal_clasp", &"link_pin"],
	&"bronze_lamp_stand": [&"metal_clasp", &"metal_clasp", &"metal_clasp"],
}

## 平时拆不了的装备（不在 [code]SALVAGE[/code] 里）也能取词条；【物尽其用】按品类留零件，照已有几件的拆法
const PARTS := {
	"weapon": [&"metal_clasp", &"link_pin"],
	"shield": [&"metal_clasp", &"metal_clasp"],
	"armor": [&"metal_clasp"],
}

## 正在按新的上限拆摞：拆的时候棋盘还会变，别再进来一次
static var _splitting := false


func card_art() -> String:
	return "level/card_next_search"


func kit_skill() -> Dictionary:
	return {"active": true,
		"name": {"zh":"拆分 · 打捆", "en":"Salvage · Bundle"},
		"text": {"zh":"在地图上拆分装备，零件落在脚下。同种白色或绿色材料可拖叠打捆，只省空间，不减重。破袋里放什么材料，就更容易搜到同一种。", "en":"Salvage gear on the map. Parts drop here. Stack matching white or green materials to save space. A sample in the rag bag boosts matching finds."}}


func installed(run: RunState) -> void:
	var held: WeakRef = weakref(run)     # 棋盘归这一局管，不能反过来再抓着它
	var check := func() -> void: _check_stitches(held.get_ref())
	run.board.changed.connect(check)
	run.storage.changed.connect(check)


func faith_changed(run: RunState) -> void:
	MovedAffix.suspend(run.board, run.active_faith_id() != &"")


## 【破烂摊】【按捆卖】的层数交给商店
func modify(run: RunState, ctx: RunContext) -> void:
	ctx.scrap_stall = Rules.rank(run, "stall") > 0
	ctx.bundle_rank = Rules.rank(run, "bundle")


## 【废料投射】：包先落地，地上放不下就不能选
func card_claimed(run: RunState, level: LevelModule, card_id: StringName, _direction: int) -> bool:
	if card_id != LAUNCHER_CARD:
		return true
	if run.items == null or run.storage == null or not level.eligible(card_id):
		return false
	var def := run.items.get_def(&"scrap_launcher")
	if def == null or not run.storage.can_admit(def):
		return false
	var pack := ItemInstance.create(def)
	if not run.storage.admit(pack):
		return false
	run.record_source(pack, "launcher")
	return true


## 投射包的弹药，【压舱货】的护甲
func compile(run: RunState, spec: CombatantSpec) -> void:
	if Rules.rank(run, "launcher") > 0:
		Ammo.compile(run, spec)
	if Rules.rank(run, "ballast") > 0 and run.carry_capacity() > 0:
		var armor := floori(spec.max_hp_int() * 0.5 * Bundle.weight(run, true) / run.carry_capacity())
		spec.baseline.ensure(BattleStats.MAX_ARMOR).base += armor * StatMath.ONE


## 打出去的材料从包里扣掉
func fight_finished(run: RunState, result: BattleResult, _won: bool) -> void:
	if not result.fired.is_empty() and not Ammo.settle(run, run.events.last_battle.get("player"), result.fired):
		push_error("投射材料清单与战前不符，未扣除物品")


## 「全拿」先往已有的捆里并
func loot_take_all(run: RunState) -> int:
	var bundled := 0
	for it: ItemInstance in run.pending_loot.items().duplicate():
		for target: ItemInstance in run.board.items():
			if Bundle.join(run, it, run.pending_loot, target, run.board) and not run.pending_loot.has_item(it.uid):
				bundled += 1
				break
	var got := InventoryService.transfer_all_prefer(run.pending_loot, run.board, run.storage)
	run.discard_loot()
	return int(got["board"]) + int(got["storage"]) + bundled


func weight_relief(run: RunState, _rules: Array) -> int:
	return Bundle.weight(run, false, true) if run.board != null else 0


func moved(run: RunState, intent: MoveIntent, entered: bool) -> void:
	if entered:
		revisit(run, intent)


func tilt_search(run: RunState, ids: Array[StringName], weights: Array[float], ordinary: bool) -> void:
	_tilt(run, ids, weights, ordinary)


## 【密针脚】盖着的地方能多捆几件；挪开了，超出来的拆到地上
static func _check_stitches(run: RunState) -> void:
	var level := LevelModule.of(run) if run != null else null
	if _splitting or level == null or level.count_of(&"card_scavenger_stitch") == 0:
		return
	_splitting = true
	for it: ItemInstance in run.board.items() + run.storage.items():
		if not it.state.has(Bundle.KEY) or (run.board.has_item(it.uid) and Bundle.Patch.covered(run.board, it)):
			continue
		var cap := Bundle.capacity(run, it.def)
		if cap > 1 and it.stack_count() > cap:
			run.storage.begin_batch()
			Bundle.Patch.trim(run, it, cap)
			run.storage.end_batch()
	_splitting = false


#region 识料、旧货眼光
## 破袋里放着的材料（和能拆出它们的东西）
static func samples(run: RunState) -> Dictionary:
	var result := {}
	var sack := Rules.bag(run, &"rag_bag")
	if sack != null:
		for uid in run.board.contents_of(sack.uid):
			var def := run.board.get_item(uid).def
			if def.has_tag(&"material"):
				result[def.id] = true
			elif def.has_tag(&"component") and Rules.rank(run, "sample") > 0:
				result[def.id] = true
				for key in SALVAGE:
					if def.id in SALVAGE[key]:
						result[key] = true
	return result


## 破袋里有的更容易翻到；同一档稀有度的总份量不变
static func _tilt(run: RunState, ids: Array[StringName], weights: Array[float], ordinary: bool) -> void:
	if ids.is_empty():
		return
	var match_ids := samples(run)
	var multiplier := 2.0 + 0.5 * Rules.rank(run, "sample")
	var eye := 0.25 * Rules.rank(run, "eye") if ordinary else 0.0
	var before := {}
	var after := {}
	for i in ids.size():
		var tier := run.items.get_def(ids[i]).rarity
		before[tier] = float(before.get(tier, 0.0)) + weights[i]
		if match_ids.has(ids[i]):
			weights[i] *= multiplier
		if SALVAGE.has(ids[i]) or run.items.get_def(ids[i]).has_tag(&"component"):
			weights[i] *= 1.0 + eye
		after[tier] = float(after.get(tier, 0.0)) + weights[i]
	for i in ids.size():
		var tier := run.items.get_def(ids[i]).rarity
		if after[tier] > 0.0:
			weights[i] *= float(before[tier]) / float(after[tier])
#endregion


#region 回头捡
## 【回头捡】【顺眼再捡】：走回搜过的搜索点，白捡一两件材料或零件
static func revisit(run: RunState, intent: MoveIntent) -> void:
	if run == null or intent == null or intent.kind != MoveIntent.STEP or intent.from_id == intent.to_id or not run.searched_nodes.has(intent.to_id) or Rules.rank(run, "return") == 0:
		return
	var node := run.map.get_node(intent.to_id)
	if node == null or NodeEvents.effective_type(node) != &"search":
		return
	var rules := run.events.rules.search
	var pool := SearchSession.candidates(rules, run.items).filter(func(id: StringName) -> bool: return run.items.get_def(id).has_any_tag([&"material", &"component"]))
	if pool.is_empty():
		return
	var weights := SearchSession.item_weights(pool, rules, run.items, run.events._depth_of(node), node.danger, node.produce)
	_tilt(run, pool, weights, false)
	var rng := run.events._rng_for(node, "return_%d" % run.travel.history.size())
	var picked: Array[StringName] = [SearchSession._pick(pool, weights, rng)]
	var again := Rules.rank(run, "again")
	if again > 0 and rng.randf() < minf(float(again) * 0.25, 0.75):
		picked.append(SearchSession._pick(pool, weights, rng))
	var added := _revisit_admit(run, picked)
	if added.is_empty():
		return
	var level := LevelModule.of(run)
	for it in added:
		run.record_source(it, "revisit")
		if level != null:
			level.note_gift(it, true)


static func _revisit_admit(run: RunState, ids: Array[StringName]) -> Array[ItemInstance]:
	var added: Array[ItemInstance] = []
	for id in ids:
		var def := run.items.get_def(id)
		if def == null or not run.storage.can_admit(def):
			return added
	for id in ids:
		var it := ItemInstance.create(run.items.get_def(id))
		if not run.storage.admit(it):
			for previous in added:
				run.storage.remove(previous.uid)
			added.clear()
			return added
		added.append(it)
	return added
#endregion


#region 拆分
static func can_salvage(run: RunState, it: ItemInstance) -> bool:
	return run.character_id == CHARACTER and run.phase == RunState.Phase.ON_MAP and it != null \
		and run.board.get_item(it.uid) == it and SALVAGE.has(it.def.id) and not it.is_pinned() \
		and not it.is_locked_by_player() and not run.board.is_locked(it.uid) and not run._merchant_owns(it.uid)


static func products(run: RunState, it: ItemInstance) -> Array:
	var result: Array = SALVAGE[it.def.id].duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:salvage:%d" % [run.run_seed, it.uid])
	if rng.randi_range(1, 100) <= [0, 20, 35, 50][Rules.rank(run, "clean")]:
		result.append(result[rng.randi_range(0, result.size() - 1)])
	return result


static func salvage(run: RunState, uid: int) -> bool:
	var original := run.board.get_item(uid)
	if not can_salvage(run, original):
		return false
	var created: Array[ItemInstance] = []
	for id in products(run, original):
		var def := run.items.get_def(id)
		if def == null or not run.storage.can_admit(def):
			return false
		created.append(ItemInstance.create(def))
	var added: Array[ItemInstance] = []
	for part in created:
		if not run.storage.admit(part):
			for previous in added:
				run.storage.remove(previous.uid)
			return false
		added.append(part)
	if run.board.remove(uid) == null:
		for part in added:
			run.storage.remove(part.uid)
		return false
	for part in added:
		run.record_source(part, "salvage", [uid])
	return true
#endregion


#region 拆东补西、物尽其用
## 有这张牌，而且没被信仰停用
static func open(run: RunState) -> bool:
	return run != null and run.character_id == &"scavenger" and run.phase == RunState.Phase.ON_MAP and run.board != null and Rules.rank(run, "transfer") > 0


## 身上自己的、没锁没固定的装备
static func _mine(run: RunState, it: ItemInstance) -> bool:
	return it != null and run.board.get_item(it.uid) == it and not it.def.is_bag and it.stack_count() == 1 and not it.is_stone() and not it.is_pinned() \
		and not it.is_locked_by_player() and not run.board.is_locked(it.uid) and not run._merchant_owns(it.uid)


## 放弃这件，词条能怎么移到 [param target] 上（[method Transfer.preview] 的行）
static func options(run: RunState, source: ItemInstance, target: ItemInstance) -> Array[Dictionary]:
	if not open(run) or not _mine(run, source) or not _mine(run, target):
		return []
	return Transfer.preview(source, target, run.items, parts_of(source.def), Rules.rank(run, "retain"))


static func parts_of(def: ItemDef) -> Array:
	return SALVAGE[def.id] if SALVAGE.has(def.id) else PARTS.get(AffixTransfer.category_of(def), [])


## 能取词条的装备：至少有一种移法
static func sources(run: RunState) -> Array[ItemInstance]:
	var out: Array[ItemInstance] = []
	if not open(run):
		return out
	for it: ItemInstance in run.board.items():
		if not ItemAffixes.of(it).is_empty() and run.board.items().any(func(to: ItemInstance) -> bool: return not options(run, it, to).is_empty()):
			out.append(it)
	return out


## 移入前后这件的那项数值（放在现在的位置上算）：[前, 后]；不参战的是空
static func numbers(run: RunState, target: ItemInstance, option: Dictionary) -> Array[int]:
	var out: Array[int] = []
	var key := _key(target, option)
	var old := MovedAffix.of(target)
	for step in 2:
		if step == 1:
			MovedAffix.put(target, int(option["target_index"]), String(option["gain"]["id"]), int(option["gain"]["value"]))
		var item := run.compile_player(true).item_of(target.uid)
		if item != null:
			out.append(item.stats.total_int_of(key))
	if old.is_empty():
		target.state.erase(MovedAffix.KEY)
	else:
		target.state[MovedAffix.KEY] = old
	return out


## 一种移法写成一行：「放进空位：伤害 +1　伤害 12 → 13」
static func option_text(run: RunState, target: ItemInstance, option: Dictionary) -> String:
	var covered: Dictionary = option["covered"]
	var gain := String(option["gain"]["text"])
	var text := UiText.t("move.free") % gain if covered.is_empty() else UiText.t("move.cover") % [String(covered["text"]), gain]
	var n := numbers(run, target, option)
	if n.size() == 2:
		text += UiText.t("move.numbers") % [Glossary.stat_name(_key(target, option)), n[0], n[1]]
	return text


## 这件的词条加在哪项战斗属性上
static func _key(target: ItemInstance, option: Dictionary) -> StringName:
	return ItemAffixes.STATS[ItemAffixes.stat_for(target.def, String((option["after"] as Dictionary)["src"]))]


## 真的移：原件没了，不给产物；【物尽其用】中了就在脚下留一件零件。留哪件跟着局种和这件走，读档重来一样。
## 返回 {ok, part}，part = 留下的那件（没有是 null）
static func take(run: RunState, source_uid: int, target_uid: int, source_index: int, target_index: int) -> Dictionary:
	var out := {"ok": false, "part": null}
	if not open(run):
		return out
	var source := run.board.get_item(source_uid)
	var target := run.board.get_item(target_uid)
	for row in options(run, source, target):
		if int(row["source_index"]) != source_index or int(row["target_index"]) != target_index:
			continue
		var part := _kept_part(run, source, row)
		if part != null and not run.storage.admit(part):
			return out
		if run.board.remove(source_uid) == null:
			if part != null:
				run.storage.remove(part.uid)
			return out
		if part != null:
			run.record_source(part, "salvage", [source_uid])
		MovedAffix.put(target, target_index, String(row["gain"]["id"]), int(row["gain"]["value"]))
		run.board.touch()
		return {"ok": true, "part": part}
	return out


static func _kept_part(run: RunState, source: ItemInstance, row: Dictionary) -> ItemInstance:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:retain:%d" % [run.run_seed, source.uid])
	if rng.randi_range(1, 100) > int(row["chance"]):
		return null
	var parts: Array = row["parts"]
	return ItemInstance.create(run.items.get_def(parts[rng.randi_range(0, parts.size() - 1)]))
#endregion


## 见 [method RoleRun.fell_token]
func fell_token() -> StringName:
	return &"bandage"
