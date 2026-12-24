## P05-5 补空槽（Codex docs/collaboration/推进/P05-5-fill.md）：费用配置、报价、一次提交、存读、重交不重扣、锁位不动、拒绝零变化、
## 与刷新按种类各抽各的、写失败回原态、全定义对照。
## 预期手算：费用照设计页的表抄；候选照「普通加工池 → 去掉现有每一条 → edge/room 不同现 → 复杂条不超上限」另写一遍（同刷新测试的手算）；
## 种类隔离用「交错做」对「单独做」的实际结果比，不拿 [AffixFill] 的函数生成预期
extends RefCounted

const SIMPLE := ["flat", "pct"]     # 其余十条都占复杂位（AFFIX-01）
const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const SLOT := "p05_fill"
## 绿装（容量 1，伤害）、蓝装（容量 2，伤害）
const GREEN := &"battle_axe"
const BLUE := &"bloodletter"
## 设计页「首测费用」：稀有度 → [金, 尘]
const FEES := {1: [20, 10], 2: [40, 20], 3: [80, 40], 4: [160, 80]}


static func _content() -> TestSupport.Content:
	return R._content()


## 一件没有词条数据的零条装备；[param dust_made] = 标准制作打出来的（新品质 1 档，带新品质标记；新品质 0 档不写标记，无从证明）
static func _bare(items: ItemDatabase, id: StringName, dust_made: bool = true) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(id), 0)
	if dust_made:
		inst.set_new_quality(1)
	return inst


## 一件蓝装，全真料打造出生一槽 flat（slots 1、无缺口），第 1 条锁成加工位
static func _blue_locked(items: ItemDatabase) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(BLUE), 0)
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "slots": 1, "rolls": [{"id": "flat", "value": 1}], "lock": 0}
	return inst


static func _snap(f: GameFlow, uid: int) -> String:
	var inst := f.meta.warehouse.get_item(uid)
	return AffixRefresh.canon({"funds": f.meta.funds, "dust": f.meta.dust, "ops": f.meta.process_ops, "fills": f.meta.fill_ops,
		"craft": f.meta.craft_ops, "pending": f.meta.process_pending, "state": inst.state if inst != null else {}})


## 手算追加候选：池子 → 去掉现有每一条 → edge/room 不同现 → 复杂条最多 cap 条
static func _hand_cands(pool: Array, have: Array, cap: int) -> Array:
	var out: Array = []
	var complex := have.filter(func(x: Variant) -> bool: return not SIMPLE.has(String(x))).size()
	for raw in pool:
		var id := String(raw)
		if have.has(id):
			continue
		if (id == "edge" and have.has("room")) or (id == "room" and have.has("edge")):
			continue
		if not SIMPLE.has(id) and complex + 1 > cap:
			continue
		out.append(id)
	return out


static func _ids(inst: ItemInstance) -> Array:
	return (ItemAffixes.of(inst).get("rolls", []) as Array).map(func(x: Variant) -> String: return String((x as Dictionary)["id"]))


static func run_config(t: TestCase) -> void:
	t.begin("P05-5 · 费用配置：process.fill 按设计页四档、正整数；缺行、零、负数、多出档位导入报错；刷新费率不变")
	var r := ItemAffixes.load_rules(ItemAffixes.PATH)
	for rarity in FEES:
		t.eq(AffixFill.fee(rarity, r), {"funds": FEES[rarity][0], "dust": FEES[rarity][1]}, "稀有度 %d：%d 金 %d 尘" % [rarity, FEES[rarity][0], FEES[rarity][1]])
	t.eq(AffixFill.fee_problems(r), [] as Array[String], "现有配置没有问题")
	t.eq(AffixRefresh.fee(4, r), {"funds": 80, "dust": 40}, "刷新费率没被改")
	var cases := {
		"缺第 2 档": func(x: Dictionary) -> void: (x["process"]["fill"] as Dictionary).erase("2"),
		"零": func(x: Dictionary) -> void: x["process"]["fill"]["1"] = {"funds": 0, "dust": 10},
		"负数": func(x: Dictionary) -> void: x["process"]["fill"]["3"] = {"funds": 80, "dust": -1},
		"小数": func(x: Dictionary) -> void: x["process"]["fill"]["4"] = {"funds": 160.5, "dust": 80},
		"多出第 5 档": func(x: Dictionary) -> void: x["process"]["fill"]["5"] = {"funds": 1, "dust": 1},
		"整张缺": func(x: Dictionary) -> void: (x["process"] as Dictionary).erase("fill"),
	}
	for name in cases:
		var bad := r.duplicate(true)
		(cases[name] as Callable).call(bad)
		t.check(not AffixFill.fee_problems(bad).is_empty(), "%s：导入报错" % name)
	var report := ImportReport.new()
	var bad2 := r.duplicate(true)
	bad2["process"]["fill"]["2"] = {"funds": 0, "dust": 0}
	ContentImporter.validate_affix_rules(ContentImporter.Context.new(), report, bad2)
	t.check(report.errors.any(func(e: Dictionary) -> bool: return str(e).contains("process.fill.2")), "导入器把 process.fill.2 报成错误")


static func run_quote(t: TestCase) -> void:
	t.begin("P05-5 · 报价：零条绿装的容量、候选、概率、费用；尘制记 dust、无标记记 legacy；预览不写回、不推进计数")
	var c := _content()
	var items := c.items
	var axe := _bare(items, GREEN)
	var old := _bare(items, GREEN, false)
	var f := S.flow(c, SLOT + "_q", 0.0)
	f.meta.funds = 1000
	f.meta.dust = 1000
	f.meta.warehouse.try_add(axe, true)
	f.meta.warehouse.try_add(old, true)
	var before := _snap(f, axe.uid)
	var p := AffixFill.plan(f.meta, axe.uid, items)
	var pool := ItemAffixes.pool(axe.def, ItemAffixes.POOL_PROCESS, items)["ok"] as Array
	var hand := _hand_cands(pool, [], 1)
	t.eq([String(p["why"]), int(p["have"]), int(p["cap"])], ["", 0, 1], "零条绿装：能补，0 / 1")
	t.eq((p["cands"] as Array).map(func(x: Variant) -> String: return String(x)), hand, "候选 = 手算")
	var odds := R._hand_odds(hand)
	for id in hand:
		t.check(absf(float((p["odds"] as Dictionary).get(StringName(id), -1.0)) - float(odds[id])) < 1e-9, "%s 概率 = 手算 %.4f" % [id, float(odds[id])])
	t.eq(p["fee"], {"funds": 20, "dust": 10}, "绿装费用 20 金 10 尘")
	t.eq(String(p["src"]), ItemAffixes.SRC_DUST, "带新品质标记（标准制作打出来的）记 dust")
	t.eq(AffixFill.src_of(old), ItemAffixes.SRC_LEGACY, "没有来源证据的零条件记 legacy")
	var q0 := ItemInstance.create(items.get_def(GREEN), 0)
	q0.set_new_quality(0)
	t.eq(AffixFill.src_of(q0), ItemAffixes.SRC_LEGACY, "新品质 0 档不留标记：无从证明，也记 legacy（不凭缺键推断）")
	t.eq(_snap(f, axe.uid), before, "预览：钱尘、计数、实例都没动")
	t.check(not axe.state.has(ItemAffixes.KEY), "预览不建词条数据")
	t.eq(AffixFill.plan(f.meta, axe.uid, items)["key"], p["key"], "同一状态再报一次：指纹一样")
	UiText.lang = "en" if UiText.lang == "zh" else "zh"
	t.eq(AffixFill.plan(f.meta, axe.uid, items)["key"], p["key"], "切语言：指纹不变")
	UiText.lang = "en" if UiText.lang == "zh" else "zh"


static func run_commit(t: TestCase) -> void:
	t.begin("P05-5 · 提交：1000 金 1000 尘补零条绿装一次 → 980 / 990、一条加工新条、没有刷新锁；存读后满槽、重交原请求都不再扣；锁首条的蓝装补后锁位、旧条、来源不变")
	var c := _content()
	var items := c.items
	var axe := _bare(items, GREEN)
	var blue := _blue_locked(items)
	var f := R._flow(c, [axe, blue])
	var q := String(AffixFill.plan(f.meta, axe.uid, items)["key"])
	var got := f.fill_affix(axe.uid, q)
	t.eq(String(got["why"]), "", "补上了")
	t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, f.meta.fill_ops], [980, 990, 1, 1], "扣 20 金 10 尘，操作号、补槽次数各 1")
	var data := ItemAffixes.of(axe)
	t.eq([String(data["src"]), int(data["slots"]), (data["rolls"] as Array).size(), data.has(AffixRefresh.LOCK_KEY)], [ItemAffixes.SRC_DUST, 0, 1, false],
		"新建数据：src dust、出生槽数 0、一条、没有刷新锁")
	var roll: Dictionary = (data["rolls"] as Array)[0]
	t.eq(String(roll["src"]), AffixRefresh.ROLL_SRC, "新条记加工来源")
	t.check(_hand_cands(ItemAffixes.pool(axe.def, ItemAffixes.POOL_PROCESS, items)["ok"] as Array, [], 1).has(String(roll["id"])), "新条在手算候选里")
	t.eq(int(roll["value"]), int(R.DMG[String(roll["id"])]), "值 = 伤害主属性那一档的值")
	t.eq(got["roll"], roll, "返回的就是写上的那条")
	# 存读
	var g := S.flow(c, R.SLOT, 0.0, null, true)
	var axe2 := g.meta.warehouse.get_item(axe.uid)
	t.eq(AffixRefresh.canon(ItemAffixes.of(axe2)), AffixRefresh.canon(data), "读档：词条原样")
	t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops, g.meta.fill_ops], [980, 990, 1, 1], "读档：钱尘计数原样")
	var before := _snap(g, axe.uid)
	t.eq(String(AffixFill.plan(g.meta, axe.uid, items)["why"]), UiText.t("fill.full"), "再看：已达槽位上限")
	t.eq(String(g.fill_affix(axe.uid, q)["why"]), UiText.t("fill.full"), "重交原请求：拒绝")
	t.eq(_snap(g, axe.uid), before, "拒绝：零变化")
	# 补后自动配料不拿它
	t.eq(StandardCraft.held_reason(g.meta, axe2), StandardCraft.HOLD_AFFIXED, "补上词条后自动配料不当料")
	# 锁首条的蓝装
	var blue2 := g.meta.warehouse.get_item(blue.uid)
	var bq := AffixFill.plan(g.meta, blue.uid, items)
	t.eq([String(bq["why"]), int(bq["have"]), int(bq["cap"])], ["", 1, 2], "蓝装出生一槽、无缺口：仍能补到 2")
	t.eq(bq["fee"], {"funds": 40, "dust": 20}, "蓝装费用 40 金 20 尘")
	t.eq(String(g.fill_affix(blue.uid, String(bq["key"]))["why"]), "", "蓝装补上了")
	var bd := ItemAffixes.of(blue2)
	t.eq([int(bd[AffixRefresh.LOCK_KEY]), String(bd["src"]), int(bd["slots"])], [0, ItemAffixes.SRC_REAL, 1], "锁位、原来源、出生槽数不变")
	t.eq((bd["rolls"] as Array)[0], {"id": "flat", "value": 1}, "旧条逐项不变")
	t.eq(String(((bd["rolls"] as Array)[1] as Dictionary)["src"]), AffixRefresh.ROLL_SRC, "第 2 条记加工来源")
	t.check(String(((bd["rolls"] as Array)[1] as Dictionary)["id"]) != "flat", "不和旧条重复")
	t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops, g.meta.fill_ops], [940, 970, 2, 2], "再扣 40 金 20 尘")
	t.eq(String(AffixRefresh.plan(g.meta, blue.uid, 1, items)["why"]), UiText.t("refresh.locked_other") % 1, "补后仍只能刷新原锁位（第 2 条不能刷）")
	t.eq(String(AffixRefresh.plan(g.meta, blue.uid, 0, items)["why"]), "", "原锁位照常能刷")


static func run_reject(t: TestCase) -> void:
	t.begin("P05-5 · 拒绝一律零变化：满槽、有空位但空池、钱或尘差一点、刷新待选、玩家锁、旧品质、锁位坏、计数坏、报价变了")
	var c := _content()
	var items := c.items
	var staff := R._staff(items, ["flat", "pct", "edge"])
	var axe := _bare(items, GREEN)
	var locked := _bare(items, GREEN)
	locked.state[ItemInstance.LOCKED_KEY] = true
	var legacy := ItemInstance.create(items.get_def(GREEN), 0)
	legacy.set_quality(1)
	var half := _blue_locked(items)
	ItemAffixes.of(half)[AffixRefresh.LOCK_KEY] = 0.5
	var far := _blue_locked(items)
	ItemAffixes.of(far)[AffixRefresh.LOCK_KEY] = 5
	var f := R._flow(c, [staff, axe, locked, legacy, half, far])
	var cases := [
		[staff.uid, UiText.t("fill.empty"), "金杖 3 / 4（flat、pct、edge）：有空位但没有可添加的词条"],
		[locked.uid, UiText.t("fill.locked"), "玩家锁着"],
		[legacy.uid, UiText.t("refresh.legacy"), "旧品质"],
		[half.uid, UiText.t("refresh.bad_data"), "锁位 0.5（不截成第 1 位）"],
		[far.uid, UiText.t("refresh.bad_data"), "锁位越界"],
	]
	for row in cases:
		var before := _snap(f, int(row[0]))
		var p := AffixFill.plan(f.meta, int(row[0]), items)
		t.eq(String(p["why"]), String(row[1]), String(row[2]))
		t.eq(String(f.fill_affix(int(row[0]), String(p["key"]))["why"]), String(row[1]), "%s：提交也拒绝" % row[2])
		t.eq(_snap(f, int(row[0])), before, "%s：零变化" % row[2])
	# 钱、尘差一点
	for pair in [["funds", 19, "refresh.no_funds"], ["dust", 9, "refresh.no_dust"]]:
		f.meta.funds = 1000
		f.meta.dust = 1000
		f.meta.set(String(pair[0]), int(pair[1]))
		var before := _snap(f, axe.uid)
		var p := AffixFill.plan(f.meta, axe.uid, items)
		t.eq(String(p["why"]), UiText.t(String(pair[2])), "%s 只有 %d：拒绝" % pair.slice(0, 2))
		t.eq(String(f.fill_affix(axe.uid, String(p["key"]))["why"]), UiText.t(String(pair[2])), "%s：提交也拒绝" % pair[0])
		t.eq(_snap(f, axe.uid), before, "%s 不够：零变化" % pair[0])
	f.meta.funds = 1000
	f.meta.dust = 1000
	# 报价变了（看完报价后钱变了也算情况变了）：拒绝，零变化
	var q := String(AffixFill.plan(f.meta, axe.uid, items)["key"])
	f.meta.process_ops += 1
	f.meta.fill_ops += 1
	var before2 := _snap(f, axe.uid)
	t.eq(String(f.fill_affix(axe.uid, q)["why"]), UiText.t("refresh.quote_changed"), "只有计数走过、这件没补过：中性的情况变了（QA-Fill-Stale 复测）")
	t.eq(String(f.fill_affix(axe.uid, "fill|x")["why"]), UiText.t("refresh.quote_changed"), "对不上的指纹：情况变了")
	t.eq(_snap(f, axe.uid), before2, "零变化")
	# 计数坏了：补槽次数比总次数大 → 两种加工都拒绝
	f.meta.fill_ops = f.meta.process_ops + 1
	t.eq(String(AffixFill.plan(f.meta, axe.uid, items)["why"]), UiText.t("process.count_bad"), "计数坏：补槽拒绝")
	t.eq(String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["why"]), UiText.t("process.count_bad"), "计数坏：刷新也拒绝")
	f.meta.fill_ops = f.meta.process_ops
	# 刷新待选期间：新的补槽拒绝；目标件本身挂着保护
	var rq := String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["key"])
	t.eq(f.refresh_affix(staff.uid, 2, rq), "", "刷新付了费，留着待选")
	var before3 := _snap(f, axe.uid)
	var p3 := AffixFill.plan(f.meta, axe.uid, items)
	t.eq(String(p3["why"]), UiText.t("fill.pending"), "刷新待选期间别的件也不能补")
	t.eq(String(f.fill_affix(axe.uid, String(p3["key"]))["why"]), UiText.t("fill.pending"), "提交也拒绝")
	t.eq(_snap(f, axe.uid), before3, "零变化")
	t.eq(AffixFill.item_why(f.meta, staff), UiText.t("fill.held"), "待选目标：保护中")


## QA-Fill-Source：来源改成不认识的值（other）或旧夹具的 loot（bloodletter 不在 loot 点名清单里）→ 主属性为空，预览、提交都拒绝，零变化；
## 合法的 real 和没有词条数据的旧物照常能补（对照）
static func run_source(t: TestCase) -> void:
	t.begin("P05-5 · QA-Fill-Source：主属性为空的来源（other / 旧夹具 loot）预览、提交都拒绝零变化；real、无来源旧物照常")
	var c := _content()
	var items := c.items
	var bad := {}
	for src in ["other", "loot"]:
		var it := _blue_locked(items)
		ItemAffixes.of(it)["src"] = src
		ItemAffixes.of(it).erase(AffixRefresh.LOCK_KEY)
		bad[src] = it
	var real := _blue_locked(items)
	t.eq(String(ItemAffixes.of(real).get("src", "")), "real", "对照件来源是 real")
	var old := _bare(items, BLUE, false)
	var f := R._flow(c, [bad["other"], bad["loot"], real, old])
	for src in bad:
		var u: int = (bad[src] as ItemInstance).uid
		t.eq(String(ItemAffixes.stat_for((bad[src] as ItemInstance).def, src)), "", "%s：主属性为空（前提）" % src)
		var before := _snap(f, u)
		var p := AffixFill.plan(f.meta, u, items)
		t.eq(String(p["why"]), UiText.t("fill.src_bad"), "%s：预览拒绝" % src)
		t.eq(String(f.fill_affix(u, String(p["key"]))["why"]), UiText.t("fill.src_bad"), "%s：提交拒绝" % src)
		t.eq(_snap(f, u), before, "%s：零变化（不扣费、不写 0 值词条）" % src)
	for row in [[real, "real"], [old, "无词条旧物"]]:
		var inst: ItemInstance = row[0]
		var n0 := _ids(inst).size()
		var res := f.fill_affix(inst.uid, String(AffixFill.plan(f.meta, inst.uid, items)["key"]))
		t.eq(String(res["why"]), "", "%s：照常能补" % row[1])
		var last: Dictionary = (ItemAffixes.of(inst)["rolls"] as Array)[n0]
		t.check(int(last.get("value", 0)) > 0, "%s：补上的值不是 0（%s）" % [row[1], last])


## QA-Fill-Stale：看过补槽报价没付，去刷新一次（占了操作号、补槽次数没动）再交旧报价 → 「情况变了」而不是「已经做过」；
## 真做过的补槽重交才是「已经做过」，都不重扣
static func run_stale_text(t: TestCase) -> void:
	t.begin("P05-5 · QA-Fill-Stale：操作号被刷新占了 → refresh.quote_changed；真补过再交 → fill.stale；都不重扣")
	var c := _content()
	var items := c.items
	var staff := R._staff(items, ["flat", "pct", "edge"])
	var axe := _bare(items, BLUE)     # 蓝装容量 2：补一条后还有空位，重交才走到「做过了」
	var f := R._flow(c, [staff, axe])
	var q := String(AffixFill.plan(f.meta, axe.uid, items)["key"])
	t.eq(f.refresh_affix(staff.uid, 2, String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["key"])), "", "转去刷新第 3 位")
	t.eq(f.choose_refresh(1, false), "", "留旧")
	t.eq([f.meta.process_ops, f.meta.fill_ops], [1, 0], "刷新占了操作号 1，补槽次数仍 0")
	var before := _snap(f, axe.uid)
	t.eq(String(f.fill_affix(axe.uid, q)["why"]), UiText.t("refresh.quote_changed"), "交原来的补槽报价：情况变了（不是做过了）")
	t.eq(_snap(f, axe.uid), before, "零变化")
	var q2 := String(AffixFill.plan(f.meta, axe.uid, items)["key"])
	t.eq(String(f.fill_affix(axe.uid, q2)["why"]), "", "按新报价补")
	var paid := _snap(f, axe.uid)
	t.eq(String(f.fill_affix(axe.uid, q2)["why"]), UiText.t("fill.stale"), "同一报价再交：已经做过")
	t.eq(_snap(f, axe.uid), paid, "不重扣")


## QA-Fill-Stale（复测退回）：两件蓝装 A、B 各拿报价，只补 B，读档后交 A 的旧报价 → A 还是 1 条，不能说「已经做过」，
## 中性的「情况变了」、零变化；A 拿新报价照常成、只扣一次。仓库正反两种顺序
static func run_stale_other_item(t: TestCase) -> void:
	t.begin("P05-5 · QA-Fill-Stale：只补了 B，A 的旧报价不说「做过了」（中性失效、零变化）；A 新报价照常；正反仓库顺序")
	var c := _content()
	var items := c.items
	for order in ["A 在前", "B 在前"]:
		var a := _blue_locked(items)
		var b := _blue_locked(items)
		var f := R._flow(c, [a, b] if order == "A 在前" else [b, a])
		var qa := String(AffixFill.plan(f.meta, a.uid, items)["key"])
		var qb := String(AffixFill.plan(f.meta, b.uid, items)["key"])
		t.eq(String(f.fill_affix(b.uid, qb)["why"]), "", "%s：只补 B" % order)
		var g := S.flow(c, R.SLOT, 0.0, null, true)
		var before := _snap(g, a.uid)
		t.eq(String(g.fill_affix(a.uid, qa)["why"]), UiText.t("process.expired"), "%s：读档后交 A 的旧报价：中性的「报价过期」（A 没补过，不说已经做过）" % order)
		t.eq(_snap(g, a.uid), before, "%s：零变化" % order)
		t.eq(_ids(g.meta.warehouse.get_item(a.uid)).size(), 1, "%s：A 还是 1 条" % order)
		t.eq(String(g.fill_affix(a.uid, String(AffixFill.plan(g.meta, a.uid, items)["key"]))["why"]), "", "%s：A 新报价照常成" % order)
		t.eq([g.meta.funds, g.meta.dust, g.meta.fill_ops], [920, 960, 2], "%s：两次各扣一次" % order)
		S.cleanup(R.SLOT)


static func run_kinds(t: TestCase) -> void:
	t.begin("P05-5 · B9 种类隔离：先补再刷 / 只刷，刷新结果一样；先刷再补 / 只补，补槽结果一样（老档 fill_ops 缺省 0，刷新种子不变）")
	var c := _content()
	var items := c.items
	var results := {}
	for order in ["refresh_only", "fill_then_refresh", "fill_only", "refresh_then_fill"]:
		ItemInstance.reset_uid_counter()
		var staff := R._staff(items, ["flat", "pct", "edge"])
		var axe := _bare(items, GREEN)
		var f := S.flow(c, SLOT + "_" + order, 0.0)
		f.meta.funds = 1000
		f.meta.dust = 1000
		f.meta.warehouse.try_add(staff, true)
		f.meta.warehouse.try_add(axe, true)
		f.save_meta()
		var steps: Array = Array(order.split("_")).filter(func(x: String) -> bool: return x == "refresh" or x == "fill")
		for step in steps:
			if step == "fill":
				t.eq(String(f.fill_affix(axe.uid, String(AffixFill.plan(f.meta, axe.uid, items)["key"]))["why"]), "", "%s：补" % order)
			else:
				t.eq(f.refresh_affix(staff.uid, 2, String(AffixRefresh.plan(f.meta, staff.uid, 2, items)["key"])), "", "%s：刷" % order)
				results[order + ":refresh"] = String((f.meta.process_pending["new"] as Dictionary)["id"])
				t.eq(f.choose_refresh(int(f.meta.process_pending["op"]), false), "", "%s：留旧收尾" % order)
		if steps.has("fill"):
			results[order + ":fill"] = _ids(axe)
		t.eq(f.meta.process_ops, steps.size(), "%s：总次数 = 做了几次" % order)
		t.eq(f.meta.fill_ops, steps.count("fill"), "%s：补槽次数" % order)
	t.eq(results["fill_then_refresh:refresh"], results["refresh_only:refresh"], "先补一次不改刷新抽到的")
	t.eq(results["refresh_then_fill:fill"], results["fill_only:fill"], "先刷一次不改补槽抽到的")


static func run_save_fail(t: TestCase) -> void:
	t.begin("P05-5 · 写失败：只读档、写入失败都全回原态、磁盘不动；恢复后同一报价再交抽到同一条、只扣一次")
	var c := _content()
	var items := c.items
	var axe := _bare(items, GREEN)
	var ref_axe := _bare(items, GREEN)
	var ref := S.flow(c, SLOT + "_ref", 0.0)
	ref.meta.funds = 1000
	ref.meta.dust = 1000
	ref.meta.warehouse.try_add(ref_axe, true)
	t.eq(String(ref.fill_affix(ref_axe.uid, String(AffixFill.plan(ref.meta, ref_axe.uid, items)["key"]))["why"]), "", "对照档：直接补")
	var f := R._flow(c, [axe])
	var q := String(AffixFill.plan(f.meta, axe.uid, items)["key"])
	var before := _snap(f, axe.uid)
	var bytes := FileAccess.get_file_as_bytes(f.meta_path)
	f.newer_slot = 1
	t.eq(String(f.fill_affix(axe.uid, q)["why"]), UiText.t("refresh.save_failed"), "只读档：撤回")
	f.newer_slot = 0
	t.eq(_snap(f, axe.uid), before, "只读档：全回原态（没有新建的词条数据）")
	t.eq(FileAccess.get_file_as_bytes(f.meta_path), bytes, "磁盘没动")
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局外档写入")
	t.eq(String(f.fill_affix(axe.uid, q)["why"]), UiText.t("refresh.save_failed"), "写入失败：撤回")
	t.eq(_snap(f, axe.uid), before, "写入失败：全回原态")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.eq(String(f.fill_affix(axe.uid, q)["why"]), "", "同一报价再交：成了")
	t.eq(_ids(axe), _ids(ref_axe), "抽到的和对照档一样（失败不换结果）")
	t.eq([f.meta.funds, f.meta.dust], [980, 990], "只扣一次")
	var g := S.flow(c, R.SLOT, 0.0, null, true)
	t.eq(_ids(g.meta.warehouse.get_item(axe.uid)), _ids(axe), "落盘了")


static func run_catalog(t: TestCase) -> void:
	t.begin("P05-5 · 全定义对照：可补集合 = 能做普通加工的全部定义（按定义动态算）；有空位却补不满的件补到最后报空池、不报满")
	var c := _content()
	var items := c.items
	var FillCatalog := load("res://tools/p05/fill_catalog.gd")
	var rows: Array = FillCatalog.catalog(items)
	var expect: Array = []
	for raw in items.ids(true):
		var def := items.get_def(raw)
		if def != null and ItemAffixes.process_cap(def) > 0 and ItemAffixes.exclusion_for(def, ItemAffixes.SRC_REAL).is_empty():
			expect.append(String(raw))
	expect.sort()
	t.eq(rows.map(func(x: Variant) -> String: return String((x as Dictionary)["id"])), expect, "可补集合 = 按规则重算的集合（双向）")
	t.check(not rows.is_empty(), "集合不空")
	var gaps := rows.filter(func(x: Variant) -> bool: return int((x as Dictionary)["max"]) < int((x as Dictionary)["cap"]))
	t.check(not gaps.is_empty(), "有补不满的样本")
	var f := S.flow(c, SLOT + "_cat", 0.0)
	f.meta.funds = 100000
	f.meta.dust = 100000
	for raw in gaps:
		var row: Dictionary = raw
		var inst := _bare(items, StringName(String(row["id"])))
		t.check(f.meta.warehouse.try_add(inst, true), "%s：放进仓库" % row["id"])
		var guard := 0
		while String(AffixFill.plan(f.meta, inst.uid, items)["why"]) == "" and guard < 8:
			guard += 1
			t.eq(String(f.fill_affix(inst.uid, String(AffixFill.plan(f.meta, inst.uid, items)["key"]))["why"]), "", "%s：补第 %d 条" % [row["id"], guard])
		var n := _ids(inst).size()
		t.check(n <= int(row["max"]) and n < int(row["cap"]), "%s：补到 %d 条（容量 %d）" % [row["id"], n, row["cap"]])
		t.eq(String(AffixFill.plan(f.meta, inst.uid, items)["why"]), UiText.t("fill.empty"), "%s：最后报「没有可添加的词条」" % row["id"])
		f.meta.warehouse.remove(inst.uid)     # 仓库放不下全部，逐件腾地方


## QA-Process-Session：两个存档位各放同编号的真料蓝装（1000/1000）。档 1 取补槽报价 → load_slot(2) 不预览直接提交、1→2→1 提交都过期，
## 两档零变化、磁盘不动；回档 1 重新报价照常补一条
static func run_process_session(t: TestCase) -> void:
	t.begin("P05-5 · QA-Process-Session：补槽报价换档、1→2→1 后提交都过期，零变化；重新报价照常")
	var c := R._content()
	var slots := SaveSlots.new("user://test_p05_fill_slots")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	for n in [1, 2]:
		ItemInstance.reset_uid_counter()
		var m := GameFlow.new_meta(c.meta_rules)
		m.funds = 1000
		m.dust = 1000
		m.warehouse.try_add(_blue_locked(c.items), true)
		slots.ensure_dir(n)
		t.eq(MetaSave.write(m, slots.meta_path(n)), OK, "写好存档位 %d" % n)
	var f := S.flow(c, "p05_fill_slots")
	f.slots = slots
	f.use_slot(1)
	var p := AffixFill.plan(f.meta, 1, c.items)
	t.eq(String(p["why"]), "", "档 1 能补")
	var q := String(p["key"])
	for back in [2, 1]:
		f.load_slot(back)
		var before := _snap(f, 1)
		var disk := FileAccess.get_file_as_bytes(slots.meta_path(back))
		t.eq(String(f.fill_affix(1, q)["why"]), UiText.t("process.expired"), "切到档 %d 交档 1 读档时的报价：过期" % back)
		t.eq([_snap(f, 1), FileAccess.get_file_as_bytes(slots.meta_path(back))], [before, disk], "档 %d 零变化、磁盘不动" % back)
	var fee: Dictionary = AffixFill.plan(f.meta, 1, c.items)["fee"]
	t.eq(String(f.fill_affix(1, String(AffixFill.plan(f.meta, 1, c.items)["key"]))["why"]), "", "档 1 重新报价：补上")
	t.eq([f.meta.funds, f.meta.dust, f.meta.fill_ops, (ItemAffixes.of(f.meta.warehouse.get_item(1))["rolls"] as Array).size()],
		[1000 - int(fee["funds"]), 1000 - int(fee["dust"]), 1, 2], "扣一次、多一条")
	t.eq(int(MetaSave.read(c.items, slots.meta_path(2), c.meta_rules).funds), 1000, "档 2 磁盘始终没扣")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	S.cleanup("p05_fill_slots")
