extends SceneTree
## v9.80（PR #1062）伤害途径：盛放的荆棘种子（受伤前反伤 3、受伤时 3 秒一次流血）挨焰纹骨钢阔剑（打中挂灼伤）打 20 秒。
## 新规则下灼伤每秒跳的不再点亮默认的「受伤前 / 受伤时」。改前改后各跑一遍对照（同一个脚本，老版本没有 route 键）
var bad := 0
func ok(c: bool, msg: String) -> void:
	print("TS1062 %s %s" % ["OK " if c else "BAD", msg])
	if not c: bad += 1

func _side(db: ItemDatabase, ids: Array, hp: float, bloom: bool) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(6, 6), 0, false)
	for id in ids:
		var inst := ItemInstance.create(db.get_def(StringName(id)))
		if bloom and inst.def.growth != null: inst.state[GrowthProfile.STAGE_KEY] = inst.def.growth.stages.size()
		if not b.try_add(inst, true): print("TS1062 放不下 ", id)
	return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(hp))

func _init() -> void:
	var db := ItemDatabase.new(); db.load_dir()
	for case in [["thorn_seed"], ["thorn_seed", "studded_leather"]]:
		var me := _side(db, case, 50000.0, true)
		var foe := _side(db, ["flame_bonesteel_broadsword"], 50000.0, false)
		var rng := RandomNumberGenerator.new(); rng.seed = 1062
		var res := BattleSim.run(me, foe, rng, 20.0)
		if has_meta("rk"): remove_meta("rk")
		var on_me := {}
		var refl := 0
		var refl_types := {}
		var bleed := 0
		var src := {}
		for raw in res.log:
			var e := raw as BattleEvent
			if e.name == BattleEvent.DAMAGE and e.side == 0:
				var k := "%s/途径%s/造成者%d/%s" % [String(e.payload.get("type", "?")), str(e.payload.get("route", "无")), e.get_int(&"source_side", -9), "直接" if e.get_bool(&"direct") else "非直接"]
				on_me[k] = int(on_me.get(k, 0)) + 1
			if e.name == BattleEvent.DAMAGE and e.side == 1 and String(e.payload.get("type", "")) == "reflect":
				refl += 1
				var k2 := "途径%s" % str(e.payload.get("route", "无"))
				refl_types[k2] = int(refl_types.get(k2, 0)) + 1
			if (e.name == BattleEvent.STATUS_APPLIED or e.name == BattleEvent.STATUS_STACKED) and e.side == 1:
				if not has_meta("sk"): set_meta("sk", str(e.payload)); print("TS1062 （挂状态事件：%s）" % str(e.payload))
				if str(e.payload).contains("bleed"): bleed += 1
			if e.name == BattleEvent.DAMAGE and e.side == 1 and String(e.payload.get("type", "")) == "reflect" and not has_meta("rk"):
				set_meta("rk", 1); print("TS1062 （第一下反伤：%s）" % str(e.payload))
		var hits := 0
		var ticks := 0
		for k in on_me:
			if String(k).ends_with("/直接"): hits += int(on_me[k])
			elif not String(k).begins_with("reflect"): ticks += int(on_me[k])
		print("TS1062 我方 %s：挨的伤害 %s" % [str(case), str(on_me)])
		print("TS1062 　　荆棘反伤 %d 下 %s；给敌人挂流血 %d 次；敌人直接伤害 %d 下、其余（灼伤跳的）%d 下" % [refl, str(refl_types), bleed, hits, ticks])
		set_meta("r%d" % case.size(), [refl, hits, ticks, bleed])
	var a: Array = get_meta("r1")
	ok(a[2] > 0, "灼伤真的跳了（%d 下）" % a[2])
	ok(a[0] <= a[1], "反伤次数（%d）不超过敌人打中的次数（%d）：灼伤跳的不点亮受伤前" % [a[0], a[1]])
	print("TS1062 完 BAD %d" % bad)
	quit(0)
