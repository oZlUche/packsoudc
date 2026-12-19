## MOD-501：背包免损概率与战后实际扣次的核对。
##
## 只读宿主：独立重放 [method WearModule._save_roll] 的那一掷（局种 + 战斗节点 + 时钟总步数 + 实例号），
## 按实际背包、供给名单列出每件该扣还是该免，再发一次真实的 [signal NodeEvents.battle_finished]，
## 对照前后余次、[signal WearModule.worn] 的次数与清单，并确认局内随机流和全局随机数没被推进。
class_name Mod501WearSave
extends RefCounted


## 独立重放的那一掷
static func roll(run_seed: int, node: Variant, steps: int, uid: int) -> float:
	var g := RandomNumberGenerator.new()
	g.seed = hash("%d:wear_save:%s:%d:%d" % [run_seed, str(node), steps, uid])
	return g.randf()


static func steps_of(run: RunState) -> int:
	if run.travel != null and run.travel.clock != null:
		return run.travel.clock.total
	return 0


## 一件道具这一场该怎么判：返回 {uid, why, roll, chance, spend}
## why：not_fed 不在供给名单 / gone 已离盘 / no_wear 没耐久 / free 全免包 / saved 概率免 / spent 扣一次 /
## paused 模块暂停 / off 磨损关 / smite 秒杀
static func judge(run: RunState, fed: Array, node: Variant, uid: int, smite: bool = false) -> Dictionary:
	var row := {"uid": uid, "why": "", "roll": -1.0, "chance": 0.0, "spend": 0, "bag": ""}
	var wm := WearModule.of(run)
	if wm == null or wm.paused:
		row["why"] = "paused"
		return row
	if not Mod08ItemKeys.on(run.mod08, Mod08ItemKeys.WEAR):
		row["why"] = "off"
		return row
	if smite:
		row["why"] = "smite"
		return row
	if not fed.has(uid):
		row["why"] = "not_fed"
		return row
	var inst := run.board.get_item(uid) if run.board != null else null
	if inst == null:
		row["why"] = "gone"
		return row
	if inst.def == null or inst.def.wear == null:
		row["why"] = "no_wear"
		return row
	var bag_uid := run.board.bag_of(uid)
	var bag := run.board.get_item(bag_uid) if bag_uid != GridInventory.EMPTY_UID else null
	if bag != null:
		row["bag"] = String(bag.def.id)
		if bag.def.bag_wear_free:
			row["why"] = "free"
			return row
		row["chance"] = bag.def.bag_wear_save_chance
		if bag.def.bag_wear_save_chance > 0.0:
			row["roll"] = roll(run.run_seed, node, steps_of(run), uid)
			if float(row["roll"]) < float(row["chance"]):
				row["why"] = "saved"
				return row
	row["why"] = "spent"
	row["spend"] = 1
	return row


## 发一次真实的战斗结束信号并对照。[param watch] = 要看的实例号（含不在名单里的）
static func check(run: RunState, node: MapNode, fed: Array, watch: Array, smite: bool = false) -> Dictionary:
	var rows: Array = []
	var before := {}
	for uid in watch:
		rows.append(judge(run, fed, node.id, int(uid), smite))
		var inst := run.board.get_item(int(uid))
		before[uid] = inst.charges() if inst != null else -2
	var spec := run.compile_player()
	var typed: Array[int] = []
	for u in fed:
		typed.append(int(u))
	spec.fed_uids = typed
	run.events.last_battle = {"player": spec, "node": node.id, "smite": smite}
	var emitted: Array = []
	var wm := WearModule.of(run)
	var on_worn := func(left: Dictionary) -> void: emitted.append(left.duplicate())
	if wm != null:
		wm.worn.connect(on_worn)
	var rng_before: Dictionary = run.rng.to_dict() if run.rng != null else {}
	seed(4242)
	run.events.battle_finished.emit(node, BattleResult.new(), true)
	var global_after := randi()
	seed(4242)
	var global_clean := randi()
	var rng_after: Dictionary = run.rng.to_dict() if run.rng != null else {}
	if wm != null:
		wm.worn.disconnect(on_worn)
	var diffs: Array[String] = []
	var want_left := {}
	for r in rows:
		var uid := int(r["uid"])
		var inst := run.board.get_item(uid)
		var after := inst.charges() if inst != null else -2
		r["before"] = before[uid]
		r["after"] = after
		var want := int(before[uid]) - int(r["spend"]) if int(before[uid]) >= 0 else int(before[uid])
		if after != want:
			diffs.append("uid %d 余次 %d，应为 %d（%s）" % [uid, after, want, r["why"]])
		if int(r["spend"]) > 0:
			want_left[uid] = want
	var want_emits := 0 if want_left.is_empty() else 1
	if emitted.size() != want_emits:
		diffs.append("worn 通知 %d 次，应为 %d" % [emitted.size(), want_emits])
	elif want_emits == 1:
		var got: Dictionary = emitted[0]
		for uid in want_left:
			if not got.has(uid) or int(got[uid]) != int(want_left[uid]):
				diffs.append("worn 清单 uid %d 不对" % uid)
	if rng_after != rng_before:
		diffs.append("局内随机流被推进")
	if global_after != global_clean:
		diffs.append("全局随机数被推进")
	return {"rows": rows, "emits": emitted.size(), "list": emitted[0] if not emitted.is_empty() else {}, "diffs": diffs}


## 用副本定义造一个包（概率改了不动共用定义）
static func bag_with(db: ItemDatabase, id: StringName, chance: float = -1.0, free: Variant = null) -> ItemInstance:
	var def := db.get_def(id)
	if chance >= 0.0 or free != null:
		def = def.duplicate() as ItemDef
		if chance >= 0.0:
			def.bag_wear_save_chance = chance
		if free != null:
			def.bag_wear_free = bool(free)
	return ItemInstance.create(def, 0)
