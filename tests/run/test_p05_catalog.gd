## P05-3 紫档同批（Codex 验证方式.md）：标准制作名单全库自动校验（[CraftCatalog]）—— 应测（作者数据）与实测（导入后真放行的）双向差集；
## 每张配方要么在名单里且逐条合格，要么说得出排除原因。再造几个隔离负例证明检查会失败：漏配方、错档、错门槛、重复、空名单、实物规则写错、排除写错、新配方没归类
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")


static func _audit(r: Dictionary) -> Dictionary:
	return CraftCatalog.audit(SmithRecipeDef.load_all(), C._items(), r)


static func run_library(t: TestCase) -> void:
	t.begin("全库：现配置 0 错；应测 = 实测（双向差集空）；每张配方都归了类；白绿 8、蓝 4、紫 3、金 1；排除的都有原因")
	var items := C._items()
	var r := StandardCraft.rules()
	var got := _audit(r)
	t.eq(got["errors"], [] as Array[String], "现配置：全库校验 0 错")
	var expected: Array[String] = []
	for key in r["tiers"]:
		if bool(r["tiers"][key].get("on", false)):
			for rid in r["tiers"][key]["recipes"]:
				expected.append(String(rid))
	expected.sort()
	var actual: Array[String] = []
	for rec in SmithRecipeDef.load_all():
		if StandardCraft.listed(rec, items):
			actual.append(String(rec.id))
	actual.sort()
	t.eq(actual.filter(func(x: String) -> bool: return not expected.has(x)), [] as Array[String], "实测 − 应测：空（没有名单外放行的）")
	t.eq(expected.filter(func(x: String) -> bool: return not actual.has(x)), [] as Array[String], "应测 − 实测：空（名单里的都真放行了）")
	var rows: Array = got["rows"]
	t.eq(rows.size(), SmithRecipeDef.load_all().size(), "全部 %d 张配方都有一行" % rows.size())
	var count := {}
	for row in rows:
		if row["status"] == "listed":
			count[int(row["rarity"])] = int(count.get(int(row["rarity"]), 0)) + 1
		else:
			t.check(String(row["reason"]) != "", "%s 排除原因：%s" % [row["id"], row["reason"]])
	t.eq([int(count.get(0, 0)) + int(count.get(1, 0)), int(count.get(2, 0)), int(count.get(3, 0)), int(count.get(4, 0))], [8, 4, 3, 1], "放行：白绿 8、蓝 4、紫 3、金 1（P05-3-gold 大魔导杖；关档场景见 test_p05_gold.run_off）")


static func run_negatives(t: TestCase) -> void:
	t.begin("隔离负例：每种写错都会被查出来（单独改一处，其余不动）")
	var base := StandardCraft.rules()
	var cases := {}
	var r1 := base.duplicate(true)
	(r1["tiers"]["3"]["recipes"] as Array).append("smith_no_such")
	cases["名单里写了不存在的配方"] = r1
	var r2 := base.duplicate(true)
	(r2["tiers"]["2"]["recipes"] as Array).append("smith_festering_blade")
	cases["紫配方列进蓝档（错档、重复）"] = r2
	var r3 := base.duplicate(true)
	r3["tiers"]["3"]["gate"] = "bogus"
	cases["门槛写错"] = r3
	var r4 := base.duplicate(true)
	for k in r4["tiers"]:
		r4["tiers"][k]["recipes"] = []
	cases["名单全空（空集合不能算通过）"] = r4
	var r5 := base.duplicate(true)
	r5["real_only"]["smith_magus_staff"] = [{"slot": "metal"}]
	cases["实物规则对不上格子"] = r5
	var r6 := base.duplicate(true)
	r6["excluded"] = {"smith_no_such": "x"}
	cases["排除里写了不存在的配方"] = r6
	var r7 := base.duplicate(true)
	r7["excluded"] = {"smith_pendulum_blade": "x", "smith_longbow": "x"}
	cases["既在名单又写排除"] = r7
	var r8 := base.duplicate(true)
	r8["excluded"] = {}
	cases["新配方没归类（钟摆刃去掉排除原因）"] = r8
	var r9 := base.duplicate(true)
	(r9["tiers"]["3"]["recipes"] as Array).erase("smith_magus_staff")
	cases["漏配方（紫档开着、魔导杖没列又没排除）"] = r9
	for blank in ["", "   "]:
		var rb := base.duplicate(true)
		rb["excluded"]["smith_pendulum_blade"] = blank
		cases["钟摆刃排除原因是%s" % ("空串" if blank == "" else "纯空白")] = rb
	for k in cases:
		var errs: Array = _audit(cases[k])["errors"]
		t.check(not errs.is_empty(), "%s：报错（%s）" % [k, "；".join(errs.slice(0, 2))])


static func run_old_coverage(t: TestCase) -> void:
	t.begin("和旧用例对照：旧的逐张检查（test_p05_craft 白绿 8 张、test_p05_blue 蓝 4 张、实物规则校验）在全库校验里都有对应行，结论一致")
	var got := _audit(StandardCraft.rules())
	var by := {}
	for row in got["rows"]:
		by[String(row["id"])] = row
	for id in C.WHITE_GREEN:
		t.eq(String((by.get(id, {}) as Dictionary).get("status", "")), "listed", "白绿 %s：放行（旧用例 test_p05_craft.run_rules）" % id)
	for id in ["smith_bloodletter", "smith_longbow", "smith_mage_staff", "smith_plate_cuirass"]:
		t.eq([String(by[id]["status"]), String(by[id]["gate"])], ["listed", StandardCraft.GATE_DISCOVERED], "蓝 %s：放行、门槛先发现（旧用例 test_p05_blue.run_rules）" % id)
	t.eq(by["smith_mage_staff"]["real"], ["slot:0"] as Array[String], "法师杖宝石格必须实物（旧用例 test_p05_blue_gem.run_config）")
	for id in ["smith_festering_blade", "smith_magus_staff", "smith_mithril_sword"]:
		t.eq([String(by[id]["status"]), String(by[id]["gate"])], ["listed", StandardCraft.GATE_EXTRACTED], "紫 %s：放行、门槛带出" % id)
	t.eq([String(by["smith_silver_ingot"]["reason"]), String(by["smith_mithril_ingot"]["reason"]), String(by["smith_copper_ingot"]["reason"])],
		[CraftCatalog.WHY_INGOT, CraftCatalog.WHY_INGOT, CraftCatalog.WHY_INGOT], "三种锭：材料锭（旧用例写的「不自动纳入」）")
	t.check(String(by["smith_pendulum_blade"]["reason"]).begins_with(CraftCatalog.WHY_CONFIG), "钟摆刃：配置排除（专属工艺）")
	t.eq(String(by["forge_flame_composite_bow"]["reason"]), CraftCatalog.WHY_FORGE, "forge 系列：专属 forge")
	t.eq([String(by["smith_grand_magus_staff"]["status"]), String(by["smith_grand_magus_staff"]["gate"])], ["listed", StandardCraft.GATE_EXTRACTED], "大魔导杖（金）：放行、extracted（原「档关着」迁到 test_p05_gold.run_off）")
