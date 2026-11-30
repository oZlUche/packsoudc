extends SceneTree
## v10.37（PR #1116，报告 425）无头：每个敌人有没有短句、按物种分；每位说话的敌人打一场真模拟，按普通 / 精英排短句，数中间句；
## 每份短句中英齐不齐（开场、赢、输）；全部短句逐字查四种中文字体
const T2 := preload("res://tests/run/test_tutorial2.gd")
func _init() -> void:
	var c: TestSupport.Content = T2._content()
	var db: EnemyDatabase = c.enemies
	var by := {}
	var talkers := []
	var silent_h := []
	var talking_nh := []
	for id in db._enemies.keys():
		var e: EnemyDef = db._enemies[id]
		var has := BarkDef.get_def(StringName(id)) != null
		var sp := String(e.species)
		by[sp] = by.get(sp, [0, 0]); by[sp][0] += 1; by[sp][1] += int(has)
		if has: talkers.append(StringName(id))
		if sp == "human" and not has: silent_h.append(id)
		if sp != "human" and has: talking_nh.append("%s(%s)" % [id, sp])
	print("HX1116 物种：%s（每项 = [敌人数, 有短句的]）" % str(by))
	print("HX1116 人型却没短句：%s；非人型却有短句：%s" % [str(silent_h), str(talking_nh)])
	var fonts := {}
	for f in ["serif_regular.otf", "serif_bold.otf", "display_heavy.otf", "zhuque_fangsong.ttf"]:
		fonts[f] = load("res://assets/fonts/" + f) as FontFile
	var chars := {}
	var bad_content := []
	var me: CombatantSpec = T2._player(c, [&"longsword", &"tower_shield", &"bag_long"] as Array[StringName])
	var maxmid := {"battle": 0, "elite": 0, "core": 0}
	for id in talkers:
		var d := BarkDef.get_def(id)
		var keys := {}
		for l in d.lines:
			keys[String(l.key)] = true
			for ch in l.text + String(l.texts.get("en", "")): chars[ch] = true
			if l.text == "" or String(l.texts.get("en", "")) == "": bad_content.append("%s/%s 缺%s" % [id, l.key, "中文" if l.text == "" else "英文"])
		for k in ["open", "win", "lose"]:
			if not keys.has(k): bad_content.append("%s 没有 %s" % [id, k])
		var foe := EnemyKit.spec_of({"enemy": String(id), "strength": 1}, db, null, c.items)
		if foe == null: print("HX1116 （%s 造不出来）" % id); continue
		var line := []
		if OS.get_environment("LONG") != "":
			me.max_hp = T2._player(c, [&"longsword", &"tower_shield", &"bag_long"] as Array[StringName]).max_hp * 6
			foe.max_hp *= 6
		for t in ["battle", "elite", "core"]:
			var rng := RandomNumberGenerator.new(); rng.seed = 1116
			var r := BattleSim.run(me, foe, rng, 180.0)
			var plan := BarkScript.plan(r.log, d, r.buffs, {}, hash(String(id)), BarkDef.mid_lines(StringName(t)))
			var mid := plan.filter(func(p): return not String(p["key"]).begins_with("open") and String(p["key"]) not in ["win", "lose"]).size()
			maxmid[t] = maxi(maxmid[t], mid)
			line.append("%s %d 句（中间 %d）" % [t, plan.size(), mid])
			if t == "elite" and OS.get_environment("LONG") != "": line.append(str(plan.map(func(p): return "%.0f %s" % [p["time"], p["key"]])))
		print("HX1116 %s「%s」：%s" % [id, Names.of(db.enemy(id)), "，".join(line)])
	print("HX1116 中间句最多：%s（上限 普通 2 / 精英 3 / 猎手首领 5）" % str(maxmid))
	print("HX1116 内容缺口 %d：%s" % [bad_content.size(), str(bad_content.slice(0, 10))])
	print("HX1116 记仇：battle %s elite %s core %s hunter %s" % [BarkDef.remembers(&"battle"), BarkDef.remembers(&"elite"), BarkDef.remembers(&"core"), BarkDef.remembers(&"hunter")])
	for fn in fonts:
		var miss := []
		for ch in chars:
			if ch.unicode_at(0) >= 33 and not (fonts[fn] as FontFile).has_char(ch.unicode_at(0)): miss.append(ch)
		print("HX1116 %s：全部短句 %d 字，缺 %d %s" % [fn, chars.size(), miss.size(), "".join(miss.slice(0, 40))])
	quit(0)
