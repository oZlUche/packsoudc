extends SceneTree
## v10.51（PR #1132，报告 426 第二批）无头：12 个新敌人的定义、元素之躯、头像、短句、名字，在敌人池里的权重；
## 长剑 + 塔盾打每只 5 个种子，看胜负和时长
const T2 := preload("res://tests/run/test_tutorial2.gd")
func _init() -> void:
	var c: TestSupport.Content = T2._content()
	var db: EnemyDatabase = c.enemies
	var ids := "ember_wisp blaze_spirit inferno_giant frost_wisp ice_spirit glacier_giant static_wisp lightning_spirit storm_giant small_ooze ooze giant_ooze".split(" ")
	var chars := {}
	for id in ids:
		var e: EnemyDef = db.enemy(StringName(id))
		if e == null: print("HX1132 %s 没有定义" % id); continue
		var bark := BarkDef.get_def(StringName(id))
		var lay: Dictionary = Nameplate.enemy_layers(StringName(id), 0)
		var en := String(e.display_names.get("en", "")) if e.get("display_names") != null else "?"
		var foe := EnemyKit.spec_of({"enemy": id, "strength": e.strength}, db, null, c.items)
		var items := []
		if foe != null and foe.get("items") != null:
			for it in foe.items: items.append(str(it.def.id) if it.get("def") != null else str(it))
		if bark != null:
			for l in bark.lines:
				for ch in l.text + String(l.texts.get("en", "")): chars[ch] = true
		var res := []
		for s in 5:
			var me: CombatantSpec = T2._player(c, [&"longsword", &"tower_shield", &"bag_long"] as Array[StringName])
			var f2 := EnemyKit.spec_of({"enemy": id, "strength": e.strength}, db, null, c.items)
			var rng := RandomNumberGenerator.new(); rng.seed = 1132 + s
			var r := BattleSim.run(me, f2, rng, 180.0)
			res.append("%s%.0f" % ["赢" if r.winner == 0 else ("输" if r.winner == 1 else "平"), r.duration * 0.0001])
		print("HX1132 %s「%s」/%s 种族 %s 强度 %d 生命 %s 之躯 %s ×%s 只带招牌 %s 头像 %s 短句 %s 身上 %s 长剑塔盾 5 场 %s" % [id, e.display_name, en, e.species, e.strength, str(e.base_stats.get("max_hp", "?")), e.element_body, str(e.element_body_taken), str(e.signature_only), str(lay.get("overlay") != null), str(bark.lines.size()) if bark != null else "无", str(items), " ".join(res)])
	var fonts := ["serif_regular.otf", "serif_bold.otf", "display_heavy.otf", "zhuque_fangsong.ttf"]
	for fn in fonts:
		var f := load("res://assets/fonts/" + fn) as FontFile
		var miss := []
		for ch in chars: if ch.unicode_at(0) >= 33 and not f.has_char(ch.unicode_at(0)): miss.append(ch)
		print("HX1132 %s：新短句 %d 字，缺 %d %s" % [fn, chars.size(), miss.size(), "".join(miss)])
	quit(0)
