extends RefCounted
## MOD-400：物品实例名称和耐久、附魔前缀。剩余次数逐档、预置附魔与后来附魔同在、铸牌后缀、无定义、空译名、指定语言与当前语言不同；
## 读回后逐件核 UID 与名字；同定义另一件不串状态；前缀不写回定义。状态只在实例副本上改，改完恢复。

const K := preload("res://core/run/mod_400/mod400_keys.gd")
const N := preload("res://core/run/mod_400/mod400_names.gd")


static func _db() -> ItemDatabase:
	var db := ItemDatabase.new()
	db.load_dir()
	return db


## 两条普通（非守护）效果行：key 与它的中文前缀
static func _effects() -> Array:
	var out: Array = []
	var e := Forge.table(&"effect")
	if e == null:
		return out
	for em in e.material:
		var ench := {"effect": String(em.key), "target": String(ForgeTable.DEFAULT)}
		var p := Forge.prefix(ench, "zh")
		if p != "" and p == Names.pick(em.prefixes, em.prefix, "zh") and not out.any(func(x: Dictionary) -> bool: return x["zh"] == p):
			out.append({"ench": ench, "zh": p, "en": Names.pick(em.prefixes, em.prefix, "en")})
		if out.size() == 2:
			break
	return out


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-400 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	var inst := ItemInstance.create(_db().get_def(&"knife"))
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: true}), {"on": true, "why": "set"}, "布尔开")
	t.eq(K.resolve({K.KEY: "off"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(N.detail(inst, "", {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")
	t.check(N.detail(inst)["same"], "缺键：照常出行")


static func run_wear(t: TestCase) -> void:
	t.begin("MOD-400 · 耐久：剩余次数逐档、归零写碎、指定语言与当前语言不同")
	var db := _db()
	var def := db.get_def(&"ice_crystal")
	t.check(def != null and def.wear != null, "冰晶石有耐久（%d 次，%d 一档）" % [def.wear.max_charges, def.wear.charge_band])
	var inst := ItemInstance.create(def)
	var stages := {}
	var bad: Array = []
	for left in range(def.wear.max_charges, -1, -1):
		inst.state[WearProfile.CHARGES_KEY] = left
		for lang in ["zh", "en"]:
			var r := N.row_for(inst, lang)
			if not r["same"]:
				bad.append([left, lang, r["name"], r["want"]])
		stages[N.row_for(inst, "zh")["stage"]] = true
	t.eq(bad, [], "0～满每一次中英都与独立拼的一致")
	t.eq(stages.size(), 10, "九档前缀 + 碎（%s）" % str(stages.keys()))
	inst.state[WearProfile.CHARGES_KEY] = 1
	t.check(N.row_for(inst, "zh")["name"].begins_with(def.wear.prefixes[0]), "剩 1 次：第一档（%s）" % N.row_for(inst, "zh")["name"])
	inst.state[WearProfile.CHARGES_KEY] = 0
	var keep := UiText.lang
	UiText.lang = "zh"
	var en := N.row_for(inst, "en")
	UiText.lang = keep
	t.check(en["same"] and en["name"].begins_with("Shattered "), "当前中文、指定英文：写英文碎前缀（%s）" % en["name"])
	inst.state.erase(WearProfile.CHARGES_KEY)
	t.eq(N.row_for(inst, "zh")["charges"], def.wear.max_charges, "没记次数按满算")


static func run_enchant(t: TestCase) -> void:
	t.begin("MOD-400 · 附魔：预置与后来附魔同在时实例的盖过预置；铸牌写「铸牌 · 前缀」；前缀不写回定义")
	var db := _db()
	var fx := _effects()
	t.eq(fx.size(), 2, "找到两条普通效果（%s）" % str(fx.map(func(x: Dictionary) -> String: return x["zh"])))
	var def := (db.get_def(&"knife").duplicate() as ItemDef)
	var pre := EnchantDef.new()
	pre.effect = StringName(fx[0]["ench"]["effect"])
	def.enchant = pre
	var a := ItemInstance.create(def)
	var b := ItemInstance.create(def)
	var ra := N.row_for(a, "zh")
	t.eq([ra["enchant_from"], ra["enchant"], ra["same"]], ["preset", fx[0]["zh"], true], "只有预置：写预置前缀（%s）" % ra["name"])
	var iso := N.isolation(a, b, {Forge.KEY: fx[1]["ench"]}, "zh")
	t.eq([iso["a"]["enchant_from"], iso["a"]["enchant"], iso["a"]["same"]], ["own", fx[1]["zh"], true], "后来附魔盖过预置（%s）" % iso["a"]["name"])
	t.check(iso["b_same"] and iso["def_same"], "同定义另一件不变、定义不被写回")
	t.eq(N.row_for(a, "zh")["enchant_from"], "preset", "副本状态已恢复")
	t.eq(N.row_for(a, "en")["same"], true, "英文同样拼对（%s）" % N.row_for(a, "en")["name"])
	var tok := ItemInstance.create(db.get_def(Forge.TOKEN_ID))
	tok.state[Forge.KEY] = fx[0]["ench"]
	var rt := N.row_for(tok, "zh")
	t.eq([rt["token"], rt["name"], rt["same"]], [true, rt["base"] + " · " + fx[0]["zh"], true], "铸牌：后缀「 · 前缀」（%s）" % rt["name"])
	var rt_en := N.row_for(tok, "en")
	t.eq([rt_en["same"], rt_en["name"].ends_with(" "), String(fx[0]["en"]).ends_with(" ")], [true, true, true], "英文铸牌：前缀自带的尾空格留在名字末尾（「%s」，只记）" % rt_en["name"])
	tok.state.erase(Forge.KEY)
	t.eq(N.row_for(tok, "zh")["name"], N.row_for(tok, "zh")["base"], "空白铸牌：只写底名")
	# 有耐久 + 附魔：耐久在前、附魔在后
	var cdef := (db.get_def(&"ice_crystal").duplicate() as ItemDef)
	cdef.enchant = pre
	var c := ItemInstance.create(cdef)
	var rc := N.row_for(c, "zh")
	t.check(rc["same"] and rc["name"] == rc["wear"] + rc["enchant"] + rc["base"], "耐久 + 附魔：耐久前缀、附魔前缀、底名（%s）" % rc["name"])


static func run_edge(t: TestCase) -> void:
	t.begin("MOD-400 · 无定义、空译名、读回 UID 与名字")
	var db := _db()
	t.eq(Names.of_item(null), "", "空实例：空串")
	var none := ItemInstance.new()
	t.eq([N.row_for(none)["name"], N.row_for(none)["same"]], ["", true], "无定义：空串")
	var def := (db.get_def(&"knife").duplicate() as ItemDef)
	def.display_names = {"en": ""}
	var k := ItemInstance.create(def)
	t.eq(N.row_for(k, "en")["name"], def.display_name, "英文译名空：回落原文")
	t.eq(N.row_for(k, "fr")["name"], def.display_name, "没有这种语言：回落原文")
	var fx := _effects()
	var crystal := ItemInstance.create(db.get_def(&"ice_crystal"))
	crystal.state[WearProfile.CHARGES_KEY] = 4
	crystal.state[Forge.KEY] = fx[1]["ench"]
	var other := ItemInstance.create(db.get_def(&"ice_crystal"))
	for lang in ["zh", "en"]:
		var rr := N.roundtrip(crystal, db, lang)
		t.check(rr["uid_same"] and rr["name_same"] and not rr["state_shared"], "读回（%s）：UID %d 与名字「%s」不变、状态不共用" % [lang, crystal.uid, rr["after"].get("name", "")])
	t.check(N.row_for(other, "zh")["name"] != N.row_for(crystal, "zh")["name"] and N.row_for(other, "zh")["stage"] == 9, "同定义另一件：满次数、无附魔（%s）" % N.row_for(other, "zh")["name"])
	t.check(db.get_def(&"ice_crystal").enchant == null, "前缀没写回定义")


static func run_real(t: TestCase) -> void:
	t.begin("MOD-400 · 全部真实道具新实例中英：宿主名字与独立拼的一致")
	var db := _db()
	var bad: Array = []
	var n := 0
	for id in db.ids():
		var def := db.get_def(id)
		if def == null:
			continue
		var inst := ItemInstance.create(def)
		n += 1
		for lang in ["zh", "en"]:
			var r := N.row_for(inst, lang)
			if not r["same"]:
				bad.append([String(id), lang, r["name"], r["want"]])
	t.check(n > 0, "道具 %d 件" % n)
	t.eq(bad.slice(0, 5), [], "全部一致")
