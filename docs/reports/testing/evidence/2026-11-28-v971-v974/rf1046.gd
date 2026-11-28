extends SceneTree
## v9.71（PR #1046）反伤改非直接：镶钉皮甲的反伤打在带圣盾（格挡 15）的敌人身上不再被挡
var bad := 0
func ok(c: bool, msg: String) -> void:
	print("RF1046 %s %s" % ["OK " if c else "BAD", msg])
	if not c: bad += 1

func _side(db: ItemDatabase, ids: Array, hp: float) -> CombatantSpec:
	var b := GridInventory.new(Vector2i(6, 6), 0, false)
	for id in ids:
		if not b.try_add(ItemInstance.create(db.get_def(StringName(id))), true): print("RF1046 放不下 ", id)
	return BattleCompiler.compile_board(b, CombatantBaseline.with_hp(hp))

func _init() -> void:
	var db := ItemDatabase.new(); db.load_dir()
	for shield in [[], ["blessed_shield"]]:
		var me := _side(db, ["studded_leather"], 50000.0)
		var foe := _side(db, ["flame_bonesteel_broadsword"] + shield, 50000.0)
		var rng := RandomNumberGenerator.new(); rng.seed = 1046
		var res := BattleSim.run(me, foe, rng, 10.0)
		var n := 0; var total := 0.0; var direct := 0
		for raw in res.log:
			var e := raw as BattleEvent
			if e.name == BattleEvent.DAMAGE and e.side == 1 and String(e.payload.get("type", e.payload.get("damage_type", ""))) == "reflect":
				n += 1; total += StatMath.to_float(e.get_int(&"amount"))
				if bool(e.payload.get("direct", false)): direct += 1
		print("RF1046 敌人带 %s：反伤 %d 下，共 %.1f，其中记为直接的 %d 下" % [str(shield) if not shield.is_empty() else "没盾", n, total, direct])
		set_meta("t%d" % shield.size(), total)
		if n == 0:
			var keys := []
			for raw in res.log:
				var e := raw as BattleEvent
				if e.name == BattleEvent.DAMAGE and e.side == 1: keys = e.payload.keys(); break
			print("RF1046 （没认出反伤，伤害事件的键：%s）" % str(keys))
	ok(float(get_meta("t1")) > 0.9 * float(get_meta("t0")), "带格挡 15 的盾（每下反伤只有 3–4 点，以前会被挡光），反伤照样打满（%.1f 对没盾 %.1f；差的一点是敌人出手的随机数不同）" % [float(get_meta("t1")), float(get_meta("t0"))])
	print("RF1046 完 BAD %d" % bad)
	quit(0)
