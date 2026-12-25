## P05-4 单槽刷新（Codex docs/collaboration/推进/P05-4-refresh.md）：规则与报价、B7 操作边界、B9 写失败与读档恢复、B10 回收账。
## 预期一律手算：费用照设计页的表抄，候选照「去掉目标条 → 不重复 → edge/room 互斥 → 复杂条不超上限 → 去掉原条」另写一遍，概率按 40 / 25 的类别权重手算；
## 不拿 [AffixRefresh] 的报价函数生成自己的预期
extends RefCounted

const SIMPLE := ["flat", "pct"]     # 其余十条都占复杂位（AFFIX-01）
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "p05_refresh"
const STAFF := &"grand_magus_staff"
## 设计页「费用与候选」的表：稀有度 → [金, 尘]
const FEES := {1: [10, 5], 2: [20, 10], 3: [40, 20], 4: [80, 40]}
## 伤害主属性的四种值（affix_rules.json，手抄）
const DMG := {"flat": 1, "pct": 5, "edge": 2, "room": 2}


static func _content() -> TestSupport.Content:
	return P00._route_content()


## 一件大魔导杖（金，4 槽），词条照 [param ids] 手写
static func _staff(items: ItemDatabase, ids: Array) -> ItemInstance:
	var inst := ItemInstance.create(items.get_def(STAFF), 0)
	var rolls: Array = []
	for id in ids:
		rolls.append({"id": String(id), "value": int(DMG[String(id)])})
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_LOOT, "slots": 4, "rolls": rolls, "miss": 4 - ids.size()}
	return inst


## 带独立存档的局外：钱尘各 1000，仓库里放 [param insts]，先落一次盘
static func _flow(c: TestSupport.Content, insts: Array) -> GameFlow:
	var f := S.flow(c, SLOT, 0.0)
	f.meta.funds = 1000
	f.meta.dust = 1000
	for inst in insts:
		f.meta.warehouse.try_add(inst, true)
	f.save_meta()
	return f


## 余额、操作号、制作次数、待选、这件的全部状态（比「零变化」用）
static func _snap(f: GameFlow, uid: int) -> String:
	var inst := f.meta.warehouse.get_item(uid)
	return AffixRefresh.canon({"funds": f.meta.funds, "dust": f.meta.dust, "ops": f.meta.process_ops, "craft": f.meta.craft_ops,
		"pending": f.meta.process_pending, "state": inst.state if inst != null else {}})


## 手算候选（独立于 AffixRefresh）：池子 → 去掉目标条后的其余条 → 不重复、edge/room 不同现、复杂条（edge/room）最多 cap 条 → 去掉原条
static func _hand_cands(pool: Array, ids: Array, slot: int, cap: int) -> Array:
	var others := ids.duplicate()
	others.remove_at(slot)
	var out: Array = []
	for raw in pool:
		var id := String(raw)
		if id == String(ids[slot]) or others.has(id):
			continue
		if (id == "edge" and others.has("room")) or (id == "room" and others.has("edge")):
			continue
		var complex := others.filter(func(x: Variant) -> bool: return not SIMPLE.has(String(x))).size()
		if not SIMPLE.has(id) and complex + 1 > cap:
			continue
		out.append(id)
	return out


## [类别权重, 类内权重]，照设计稿抄（docs/plans/2026-12-15-p05-p07-synergies.md 第二节）：数值、空间、联动、代价
const CATS := [[40.0, {"flat": 1.0, "pct": 1.0}], [25.0, {"edge": 1.0, "room": 1.0}],
	[25.0, {"grip": 12.0, "abreast": 10.0, "physic": 8.0, "counter": 10.0, "seam": 6.0}], [10.0, {"laden": 8.0, "bulky": 6.0, "thin": 6.0}]]


## 手算概率：先在有候选的类别里按类别权重，再按类内权重
static func _hand_odds(cands: Array) -> Dictionary:
	var ids := cands.map(func(x: Variant) -> String: return String(x))
	var live: Array = []
	var total := 0.0
	for row in CATS:
		var mine := ids.filter(func(x: String) -> bool: return (row[1] as Dictionary).has(x))
		if not mine.is_empty():
			live.append([row, mine])
			total += float(row[0])
	var out := {}
	for pair in live:
		var inside: Dictionary = pair[0][1]
		var sum := 0.0
		for id in pair[1]:
			sum += float(inside[id])
		for id in pair[1]:
			out[id] = float(pair[0][0]) / total * float(inside[id]) / sum
	return out


static func _ids(arr: Array) -> Array:
	return arr.map(func(x: Variant) -> String: return String(x))


static func run_config(t: TestCase) -> void:
	t.begin("P05-4 · 费率：实际配置按档 10/5、20/10、40/20、80/40；缺行、负数、小数都拒绝报价（不回落为免费），导入报错")
	var r := ItemAffixes.load_rules(ItemAffixes.PATH)
	for rarity in FEES:
		t.eq(AffixRefresh.fee(rarity, r), {"funds": FEES[rarity][0], "dust": FEES[rarity][1]}, "稀有度 %d：照设计页的表" % rarity)
	t.eq(AffixRefresh.fee_problems(r), [] as Array[String], "实际配置：四档都有")
	for bad in [{"funds": -1, "dust": 5}, {"funds": 10}, {"funds": 10.5, "dust": 5}, "x"]:
		var r2 := r.duplicate(true)
		r2["process"]["refresh"]["1"] = bad
		t.eq(AffixRefresh.fee(1, r2), {}, "坏费率 %s：没有费率" % str(bad))
		t.eq(AffixRefresh.fee_problems(r2).size(), 1, "坏费率 %s：导入报一条" % str(bad))
	var r3 := r.duplicate(true)
	r3.erase("process")
	t.eq(AffixRefresh.fee_problems(r3).size(), 4, "整张费率表没了：四档各报一条")
	var c := _content()
	var staff := _staff(c.items, ["flat", "pct"])
	var f := _flow(c, [staff])
	ItemAffixes.set_rules_for_test(r3)
	var before := _snap(f, staff.uid)
	var p := AffixRefresh.plan(f.meta, staff.uid, 0, c.items)
	t.eq(String(p["why"]), UiText.t("refresh.fee_bad"), "没有费率：拒绝报价，说配置错了")
	t.eq(f.refresh_affix(staff.uid, 0, String(p["key"])), UiText.t("refresh.fee_bad"), "没有费率：提交被拒")
	t.eq(_snap(f, staff.uid), before, "没有费率：零变化")
	ItemAffixes.set_rules_for_test(ItemAffixes.load_rules(ItemAffixes.PATH))
	S.cleanup(SLOT)


static func run_samples(t: TestCase) -> void:
	t.begin("P05-4 · 候选、权重、费用：按当前定义遍历每件可加工装备 × 每种合法词条组合 × 每一位，和手算对；应测与实测 ID 差集为空；简报里的代表样本逐条对")
	var c := _content()
	var items := c.items
	var r := ItemAffixes.rules()
	var meta := MetaState.new(GameFlow.load_meta_rules())
	meta.funds = 100000
	meta.dust = 100000
	var expect: Array[String] = []
	var tested: Array[String] = []
	var bad: Array[String] = []
	var counts := {"empty": 0, "single": 0, "multi": 0}
	for raw in items.ids(true):
		var def := items.get_def(raw)
		if def == null or def.combat == null or def.is_bag:
			continue
		var pool: Array = ItemAffixes.pool(def, ItemAffixes.POOL_PROCESS, items, r)["ok"]
		var cap_slots := ItemAffixes.process_cap(def, r)
		if pool.is_empty() or cap_slots <= 0:
			continue
		expect.append(String(def.id))
		var cap := ItemAffixes.complex_cap(def.rarity, r)
		var stat := ItemAffixes.main_stat(def, r)
		var n := pool.size()
		var did := false
		for mask in range(1, 1 << n):
			var ids: Array = []
			for b in n:
				if mask & (1 << b):
					ids.append(String(pool[b]))
			var complex := ids.filter(func(x: Variant) -> bool: return not SIMPLE.has(String(x))).size()
			if ids.size() > cap_slots or complex > cap or (ids.has("edge") and ids.has("room")):
				continue
			var inst := ItemInstance.create(def, 0)
			var rolls: Array = []
			for id in ids:
				rolls.append({"id": id, "value": ItemAffixes.value_of(StringName(id), def, r, stat)})
			inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "slots": ids.size(), "rolls": rolls}
			meta.warehouse.try_add(inst, true)
			for i in ids.size():
				var want := _hand_cands(pool, ids, i, cap)
				var p := AffixRefresh.plan(meta, inst.uid, i, items)
				var got := _ids(p["cands"])
				var fee: Dictionary = p["fee"]
				var hand_odds := _hand_odds(want)
				var odds_ok := true
				for id in want:
					odds_ok = odds_ok and absf(float((p["odds"] as Dictionary).get(StringName(id), -1.0)) - float(hand_odds[id])) < 1e-9
				var fee_ok: bool = [int(fee.get("funds", -1)), int(fee.get("dust", -1))] == FEES[def.rarity]
				var why_ok := String(p["why"]) == ("" if not want.is_empty() else UiText.t("refresh.empty"))
				if got != want or not odds_ok or not fee_ok or not why_ok:
					bad.append("%s %s #%d：手算 %s 实测 %s %s" % [def.id, ids, i, want, got, p["why"]])
				counts["empty" if want.is_empty() else ("single" if want.size() == 1 else "multi")] += 1
				did = true
			meta.warehouse.remove(inst.uid)
		if did:
			tested.append(String(def.id))
	var missing := expect.filter(func(x: Variant) -> bool: return not tested.has(x))
	var extra := tested.filter(func(x: Variant) -> bool: return not expect.has(x))
	print("P05-4 刷新遍历：应测 %d 件、实测 %d 件；应测-实测 %s；实测-应测 %s；空 %d、一项 %d、多项 %d" % [expect.size(), tested.size(), missing, extra,
		counts["empty"], counts["single"], counts["multi"]])
	t.eq([missing, extra], [[], []], "应测与实测 ID 双向差集为空（%d 件）" % expect.size())
	t.eq(bad, [] as Array[String], "每件每组合每一位：候选、概率、费用、能否提交都和手算一样")
	t.eq([counts["empty"], counts["single"], counts["multi"]], [752, 1218, 3002], "分类计数同只读样本（四条词缀时是 264 / 598 / 1199，AFFIX-01 加八条后组合变多；此前：924413a0e 是 1011，之后三角色的新装备多出 7 项，狭缝盾 7 项，雷殿重锤一项 4、多项 14，冰封渡口与精英身上的武器多项 8，母鹫利爪一项 4、多项 10，GEAR-01 七件多出 4 / 18 / 47 项，GEAR-02 五件多出 10 / 14 / 27 项，ELITE-02 两件多出 8 / 20 项，雪橇犬牙和头犬牙多出 4 / 6 / 14 项，矿锄和冰镐多出 8 / 20 项，割胶刀多项 4，MAP06-E 修枝刀一项 4、多项 10；MAP07-B 船骸敌人的武器、MAP07-E 系缆棒按新词条数；MAP07-D 船锚和水鞭、ELITE-04 长钩和短刀按新词条数多出 20 / 40 / 86 项，喊山号、硬木尺、没有指针的钟面各多出 10 / 19 项；TRANSFORM-01 四件剑盾多出 14 / 10 / 33 项；监工的镐和 SET-01 五件多出 10 / 10 / 24 项；老三张图三位新精英的武器多项 17；WOOD-BOSS-03 年轮斧和树皮手多出 10 / 10 / 30 项；第二十四批的新武器多出 10 / 10 / 24 项；FUSE-01 合出来的多出 52 / 40 / 123 项；12-24 换占格后变大的武器装进包就没有空格，【留白】不再出，少 24 / 56 / 104 项；12-25 傀儡胸壳有一行五格，五格长的武器放进去还有空格，【留白】又能出，多 6 / 12 项）")
	# 简报里的代表样本（手抄）
	var staff := _staff(items, ["flat", "pct", "edge"])
	meta.warehouse.try_add(staff, true)
	for row in [[0, []], [1, []], [2, ["room", "grip", "counter", "laden"]]]:
		t.eq(_ids(AffixRefresh.plan(meta, staff.uid, int(row[0]), items)["cands"]), row[1], "大魔导杖 flat、pct、edge 刷第 %d 位 → %s" % [int(row[0]) + 1, row[1]])
	var two := _staff(items, ["flat", "pct"])
	meta.warehouse.try_add(two, true)
	var p2 := AffixRefresh.plan(meta, two.uid, 0, items)
	t.eq([_ids(p2["cands"]), snappedf(float((p2["odds"] as Dictionary)[&"edge"]), 0.001)], [["edge", "room", "grip", "counter", "laden"], snappedf(25.0 / 60.0 / 2.0, 0.001)], "只有 flat、pct 的大魔导杖刷 flat → 空间 25 / 60 两条平分，另有联动、代价条（不整件禁用）")


static func run_b7(t: TestCase) -> void:
	t.begin("P05-4 · B7：取消、空池、付费、保护、重复请求、留旧、旧号重放、换位拒绝、同位再付费、换新、换编号保锁、少一金少一尘、旧报价、制作随机流不受影响")
	ItemAffixes.set_rules_for_test(TestSupport.p04_affix_rules())     # 这里要「只剩一种结果」的位子
	var c := _content()
	var items := c.items
	var staff := _staff(items, ["flat", "pct", "edge"])
	var other := _staff(items, ["flat", "pct"])
	var f := _flow(c, [staff, other])
	var u := staff.uid
	# 取消 = 只看报价不提交：零变化
	var before := _snap(f, u)
	var q := String(AffixRefresh.plan(f.meta, u, 2, items)["key"])
	AffixRefresh.plan(f.meta, u, 2, items)
	t.eq(_snap(f, u), before, "反复预览、取消：零变化（操作号不动）")
	# 空池
	var pe := AffixRefresh.plan(f.meta, u, 0, items)
	t.eq(String(pe["why"]), UiText.t("refresh.empty"), "刷 flat：没有可换的")
	t.eq(f.refresh_affix(u, 0, String(pe["key"])), UiText.t("refresh.empty"), "空池提交被拒")
	t.eq(_snap(f, u), before, "空池：钱、尘、锁位、操作号、随机流、待选都不变")
	# 付费刷 edge
	t.eq(f.refresh_affix(u, 2, q), "", "刷 edge：付了")
	t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, AffixRefresh.lock_of(staff)], [1000 - 80, 1000 - 40, 1, 2], "扣 80 金 40 尘；操作号 1；第 3 位锁成加工位")
	t.eq((f.meta.process_pending["new"] as Dictionary)["id"], "room", "唯一候选 room")
	t.eq(_ids((ItemAffixes.of(staff)["rolls"] as Array).map(func(x: Variant) -> String: return String((x as Dictionary)["id"]))), ["flat", "pct", "edge"], "选之前词条不变")
	t.eq(f.meta.craft_ops, 0, "制作次数不动（随机流分开）")
	# 保护
	t.check(staff.is_locked_by_player(), "待选目标受保护")
	staff.state[ItemInstance.LOCKED_KEY] = false
	t.check(staff.is_locked_by_player(), "玩家手动解锁也解不开")
	t.eq(f.meta.sell_item(u), -1, "不能卖")
	t.eq(int(Alchemy.preview(f.meta, [u], 0.5, null, items)["count"]), 0, "不能炼化")
	t.eq(StandardCraft.held_reason(f.meta, staff), StandardCraft.HOLD_LOCKED, "不当制作材料")
	t.check(f.begin(c.chapter, null, 1405, [u] as Array[int]) == null, "不能带出")
	t.check(f.meta.warehouse.get_item(u) == staff, "带出被拒后还在仓库")
	t.check(not other.is_locked_by_player(), "别的件照常")
	var po := AffixRefresh.plan(f.meta, other.uid, 0, items)
	t.eq(String(po["why"]), UiText.t("refresh.pending"), "有待选时别的件也先不能刷（每档一笔）")
	# 重复请求
	var mid := _snap(f, u)
	t.eq(f.refresh_affix(u, 2, q), "", "双击 / 重交同一请求：返回已存待选")
	t.eq(_snap(f, u), mid, "不重抽不重扣")
	# 留旧
	t.eq(f.choose_refresh(1, false), "", "保留原词条")
	t.eq(_ids((ItemAffixes.of(staff)["rolls"] as Array).map(func(x: Variant) -> String: return String((x as Dictionary)["id"]))), ["flat", "pct", "edge"], "留旧：词条不变")
	t.eq([f.meta.funds, f.meta.dust, AffixRefresh.lock_of(staff), staff.state.has(AffixRefresh.HOLD_KEY)], [920, 960, 2, false], "留旧不退费、不解锁、保护撤掉")
	t.eq(f.choose_refresh(1, true), UiText.t("refresh.no_pending"), "已结清的旧号：拒绝重放")
	t.eq(f.refresh_affix(u, 2, q), UiText.t("refresh.quote_changed"), "旧报价（旧操作号）：不自动改用新编号")
	# 换位拒绝
	var pl := AffixRefresh.plan(f.meta, u, 1, items)
	t.eq(String(pl["why"]), UiText.t("refresh.locked_other") % 3, "锁了第 3 位：别的位拒绝")
	# 少一金、少一尘
	f.meta.funds = 79
	var s79 := _snap(f, u)
	var p79 := AffixRefresh.plan(f.meta, u, 2, items)
	t.eq([String(p79["why"]), f.refresh_affix(u, 2, String(p79["key"]))], [UiText.t("refresh.no_funds"), UiText.t("refresh.no_funds")], "少一金：拒绝")
	t.eq(_snap(f, u), s79, "少一金：零变化")
	f.meta.funds = 80
	f.meta.dust = 39
	var s39 := _snap(f, u)
	t.eq(f.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, items)["key"])), UiText.t("refresh.no_dust"), "少一尘：拒绝")
	t.eq(_snap(f, u), s39, "少一尘：零变化")
	f.meta.funds = 920
	f.meta.dust = 960
	# 旧报价：报价后词条变了、费率变了
	var q2 := String(AffixRefresh.plan(f.meta, u, 2, items)["key"])
	((ItemAffixes.of(staff)["rolls"] as Array)[0] as Dictionary)["value"] = 9
	var s_q := _snap(f, u)
	t.eq(f.refresh_affix(u, 2, q2), UiText.t("refresh.quote_changed"), "报价后词条变了：旧报价提交不了")
	t.eq(_snap(f, u), s_q, "旧报价：零变化")
	((ItemAffixes.of(staff)["rolls"] as Array)[0] as Dictionary)["value"] = 1
	var r2 := ItemAffixes.load_rules(ItemAffixes.PATH).duplicate(true)
	r2["process"]["refresh"]["4"] = {"funds": 81, "dust": 40}
	ItemAffixes.set_rules_for_test(r2)
	t.eq(f.refresh_affix(u, 2, q2), UiText.t("refresh.quote_changed"), "报价后费率变了：旧报价提交不了")
	ItemAffixes.set_rules_for_test(ItemAffixes.load_rules(ItemAffixes.PATH))
	# 同位再付费，换新
	var q3 := String(AffixRefresh.plan(f.meta, u, 2, items)["key"])
	t.eq(f.refresh_affix(u, 2, q3), "", "同位再付费")
	t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops], [840, 920, 2], "又扣 80 金 40 尘；操作号 2")
	var board_before := _compile_damage(items, staff)
	t.eq(f.choose_refresh(2, true), "", "换用新词条")
	var rolls: Array = ItemAffixes.of(staff)["rolls"]
	t.eq(AffixRefresh.canon(rolls), AffixRefresh.canon([{"id": "flat", "value": 1}, {"id": "pct", "value": 5}, {"id": "room", "value": 2, "src": "process"}]),
		"只换第 3 位（来源记加工），其余位原样")
	t.eq([String(ItemAffixes.of(staff)["src"]), AffixRefresh.lock_of(staff), int(ItemAffixes.of(staff)["miss"])], ["loot", 2, 1], "物品原始来源、锁位、第四槽空位都不动")
	t.eq(ItemAffixes.problems(staff.def, ItemAffixes.of(staff), items), [] as Array[String], "换新后整份词条仍合法")
	# 实际战斗效果：和手写成 flat、pct、room 的同一件比
	var twin := _staff(items, ["flat", "pct", "room"])
	t.eq(_compile_damage(items, staff), _compile_damage(items, twin), "换新后编译出的伤害 = 手写 flat、pct、room 的同一件")
	t.check(board_before > _compile_damage(items, staff), "同一摆法（棋盘角上、不在包里）：换新前贴边生效，换新后留白休眠 → 伤害低了")
	# 换编号保锁
	var moved := ItemInstance.from_dict(staff.to_dict(), items)
	moved.uid = staff.uid + 1000
	t.eq(AffixRefresh.lock_of(moved), 2, "换编号（仓库 ↔ 局内整份复制 state）后锁位还在第 3 位")
	var disk := MetaSave.read(items, f.meta_path, GameFlow.load_meta_rules())
	t.eq(AffixRefresh.lock_of(disk.warehouse.get_item(u)), 2, "存读后锁位还在")
	t.eq([disk.process_ops, disk.craft_ops], [2, 0], "操作号落盘 2，制作次数 0")
	S.cleanup(SLOT)
	ItemAffixes.set_rules_for_test({})


## 大魔导杖单件放在 8×6 不要包的棋盘左上角（贴边）编译出的伤害
static func _compile_damage(items: ItemDatabase, inst: ItemInstance) -> int:
	var board := GridInventory.new(Vector2i(8, 6), 1, false)
	var copy := ItemInstance.from_dict(inst.to_dict(), items)
	board.place(copy, Vector2i.ZERO, 0)
	var it := BattleCompiler.compile(board, CompileInput.new()).item_of(copy.uid)
	return it.stats.total_of(ItemAffixes.STATS[&"damage"]) if it != null else -999


static func run_b9(t: TestCase) -> void:
	t.begin("P05-4 · B9：确认 / 选择时写失败全回原态；写成后未提示即退出、读档后先恢复已付结果（不按新费率重算）；扣款后落盘前中断不能白抽；双击、读档重交；与待入库奖励各处理一次")
	var c := _content()
	var items := c.items
	var staff := _staff(items, ["flat", "pct", "edge"])
	var f := _flow(c, [staff])
	var u := staff.uid
	var q := String(AffixRefresh.plan(f.meta, u, 2, items)["key"])
	# 确认时写失败：只读档、写入失败
	var before := _snap(f, u)
	var bytes := FileAccess.get_file_as_bytes(f.meta_path)
	f.newer_slot = 1
	t.eq(f.refresh_affix(u, 2, q), UiText.t("refresh.save_failed"), "确认 · 只读档：撤回")
	f.newer_slot = 0
	t.eq(_snap(f, u), before, "确认 · 只读档：余额、实例、锁位、操作号、待选全回原态")
	t.eq(FileAccess.get_file_as_bytes(f.meta_path), bytes, "确认 · 只读档：磁盘没动")
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局外档写入")
	t.eq(f.refresh_affix(u, 2, q), UiText.t("refresh.save_failed"), "确认 · 写入失败：撤回")
	t.eq(_snap(f, u), before, "确认 · 写入失败：全回原态")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	# 扣款后落盘前中断：内存里抽了，没存就没了；读档后同一操作号重抽是同一个结果（白抽不了）
	t.eq(AffixRefresh.submit(f.meta, u, 2, q, items), "", "内存里提交（模拟落盘前中断）")
	var lost := (f.meta.process_pending["new"] as Dictionary).duplicate()
	var crash := MetaSave.read(items, f.meta_path, GameFlow.load_meta_rules())
	t.eq([crash.funds, crash.dust, crash.process_ops, crash.process_pending], [1000, 1000, 0, {}], "中断：磁盘上没扣费、没待选")
	var g := S.flow(c, SLOT, 0.0, null, true)
	var gq := String(AffixRefresh.plan(g.meta, u, 2, items)["key"])
	t.eq(g.refresh_affix(u, 2, gq), "", "重进后再付费")
	t.eq(AffixRefresh.canon(g.meta.process_pending["new"]), AffixRefresh.canon(lost), "同一操作号 → 同一结果（中断不换来免费的另一抽）")
	# 写成后未提示即退出：读档恢复已付结果；重交同一请求不重扣；费率变了也不重算
	var r2 := ItemAffixes.load_rules(ItemAffixes.PATH).duplicate(true)
	r2["process"]["refresh"]["4"] = {"funds": 500, "dust": 500}
	ItemAffixes.set_rules_for_test(r2)
	var h := S.flow(c, SLOT, 0.0, null, true)
	t.eq([h.meta.funds, h.meta.dust, h.meta.process_ops], [920, 960, 1], "读档：扣过一次")
	t.eq(AffixRefresh.canon(h.meta.process_pending["new"]), AffixRefresh.canon(lost), "读档：待选还是那一条")
	t.eq(h.meta.process_pending["paid"], {"funds": 80, "dust": 40}, "读档：实付照旧（不按新费率 500 重算）")
	t.check(h.meta.warehouse.get_item(u).is_locked_by_player(), "读档：目标仍受保护")
	t.eq(h.refresh_affix(u, 2, gq), "", "读档后重交同一请求（同一份完整报价）：返回已存待选")
	t.eq([h.meta.funds, h.meta.dust, h.meta.process_ops], [920, 960, 1], "重交：不重扣不重抽")
	# QA-Refresh-Quote：同 op、同 uid 的别的报价、截断前缀都不算同一请求
	var pend_before := AffixRefresh.canon(h.meta.process_pending)
	for bad in ["%d|%d|" % [int(h.meta.process_pending.get("op", 0)), u], gq.substr(0, gq.length() - 1), gq + "x", gq.replace("|80|", "|81|")]:
		t.eq(h.refresh_affix(u, 2, bad), UiText.t("refresh.pending"), "重交别的报价（%s…）：还有待选，拒绝" % bad.substr(0, 24))
	t.eq([h.meta.funds, h.meta.dust, h.meta.process_ops, AffixRefresh.canon(h.meta.process_pending)], [920, 960, 1, pend_before], "别的报价：不扣不抽、待选原样")
	ItemAffixes.set_rules_for_test(ItemAffixes.load_rules(ItemAffixes.PATH))
	# 待入库奖励并存：各自处理一次
	var gift := ItemInstance.create(items.get_def(&"iron_ore"), 0)
	gift.uid = h.meta.allocate_uid()
	h.meta.reward_pending.append(gift)
	t.check(h.save_meta(), "存一份待选 + 待入库都有的档")
	var k := S.flow(c, SLOT, 0.0, null, true)
	t.eq([k.meta.reward_pending.size(), k.meta.process_pending.is_empty()], [1, false], "读档：两样都在")
	t.eq(k.meta.store_pending(), 1, "待入库的放进仓库一次")
	t.eq([k.meta.reward_pending.size(), k.meta.store_pending(), k.meta.process_pending.is_empty()], [0, 0, false], "再放一次没有了；待选不受影响")
	# 选择时写失败
	var sel := _snap(k, u)
	k.newer_slot = 1
	t.eq(k.choose_refresh(1, true), UiText.t("refresh.save_failed"), "选择 · 只读档：撤回")
	k.newer_slot = 0
	t.eq(_snap(k, u), sel, "选择 · 只读档：回到原待选（不退费、不解锁、词条没换）")
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住局外档写入")
	t.eq(k.choose_refresh(1, false), UiText.t("refresh.save_failed"), "选择留旧 · 写入失败：撤回")
	t.eq(_snap(k, u), sel, "选择留旧 · 写入失败：回到原待选")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.eq(k.choose_refresh(1, true), "", "恢复后：换新")
	t.eq(k.choose_refresh(1, true), UiText.t("refresh.no_pending"), "双击选择：第二下没有待选")
	var end := MetaSave.read(items, f.meta_path, GameFlow.load_meta_rules())
	t.eq([end.funds, end.dust, end.process_ops, end.process_pending, String(((ItemAffixes.of(end.warehouse.get_item(u))["rolls"] as Array)[2] as Dictionary)["id"])],
		[920, 960, 1, {}, String(lost["id"])], "磁盘：只扣一次、待选清掉、第 3 位换成新条")
	# 异常记录：目标不见了 —— 只能留旧收尾，不重抽、不删件、不退费
	var odd := _flow(c, [_staff(items, ["flat", "pct", "edge"])])
	var ou: int = odd.meta.warehouse.items()[0].uid
	t.eq(odd.refresh_affix(ou, 2, String(AffixRefresh.plan(odd.meta, ou, 2, items)["key"])), "", "付了")
	var gone: ItemInstance = odd.meta.warehouse.get_item(ou)
	odd.meta.warehouse.remove(ou)
	t.eq(AffixRefresh.pending_why(odd.meta), UiText.t("refresh.pending_lost"), "目标不见了：说清楚")
	t.eq(odd.choose_refresh(1, true), UiText.t("refresh.pending_lost"), "不能换新")
	t.eq(odd.choose_refresh(1, false), "", "只能留旧收尾")
	t.eq([odd.meta.funds, odd.meta.dust, odd.meta.process_ops], [920, 960, 1], "不退费、不重收、不重抽")
	t.not_null(gone, "件没被删（只是不在仓库，测试拿走的）")
	S.cleanup(SLOT)


## QA-Refresh-Pending：存档里的待选被改坏（选位、操作号、新条 id、新条值、来源、种类、旧条）—— 读档后不许换新，只许留旧收尾：
## 清待选、摘保护、不退费、不重抽、不再扣，词条停在提交前（锁位照付费时的）
static func run_pending_bad(t: TestCase) -> void:
	t.begin("P05-4 · QA-Refresh-Pending：待选记录被改坏（选位 / 操作号 / 新条 id / 新条值 / 来源 / 种类 / 旧条）→ 只能留旧：换新拒绝、零变化；留旧清待选摘保护、不退不扣不重抽；没改坏的照常能换新")
	var c := _content()
	var items := c.items
	var bad := {
		"选位改成 0": func(p: Dictionary) -> void: p["slot"] = 0,
		"操作号改成 8": func(p: Dictionary) -> void: p["op"] = 8,
		"新条 id 改成 flat（与第 1 位重复）": func(p: Dictionary) -> void: (p["new"] as Dictionary)["id"] = "flat",
		"新条值改成 77": func(p: Dictionary) -> void: (p["new"] as Dictionary)["value"] = 77,
		"新条来源改掉": func(p: Dictionary) -> void: (p["new"] as Dictionary)["src"] = "loot",
		"种类改掉": func(p: Dictionary) -> void: p["kind"] = "reroll",
		"旧条改掉": func(p: Dictionary) -> void: (p["old"] as Dictionary)["value"] = 99,
	}
	for k in [""] + bad.keys():
		var f := _flow(c, [_staff(items, ["flat", "pct", "edge"])])
		var u: int = f.meta.warehouse.items()[0].uid
		var rolls_before := AffixRefresh.canon((ItemAffixes.of(f.meta.warehouse.get_item(u))["rolls"] as Array))
		t.eq(f.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, items)["key"])), "", "%s：付费刷第 3 位" % (k if k != "" else "对照"))
		var pend := f.meta.process_pending
		if k != "":
			(bad[k] as Callable).call(pend)
		t.check(f.save_meta(), "%s：存一份档" % (k if k != "" else "对照"))
		var g := S.flow(c, SLOT, 0.0, null, true)
		var op := int(g.meta.process_pending.get("op", -1))
		if k == "":
			t.eq(AffixRefresh.pending_why(g.meta, items), "", "对照：没改坏，待选对得上")
			t.eq(g.choose_refresh(op, true), "", "对照：能换新")
			# QA-Refresh-Quote：已结清后拿付费时那份报价重放 → 拒绝，不扣不抽
			var settled := _snap(g, u)
			t.check(g.refresh_affix(u, 2, String(pend.get("key", ""))) != "", "对照：已结清后重放原报价：拒绝")
			t.eq(_snap(g, u), settled, "对照：重放后零变化（不扣、不抽、不新开待选）")
			S.cleanup(SLOT)
			continue
		t.eq(AffixRefresh.pending_why(g.meta, items), UiText.t("refresh.pending_bad"), "%s：读档后说记录对不上" % k)
		var before := _snap(g, u)
		t.eq(g.choose_refresh(op, true), UiText.t("refresh.pending_bad"), "%s：换新拒绝" % k)
		t.eq(_snap(g, u), before, "%s：换新拒绝后零变化" % k)
		t.eq(g.choose_refresh(op, false), "", "%s：留旧收尾" % k)
		var inst := g.meta.warehouse.get_item(u)
		t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops, g.meta.process_pending], [920, 960, 1, {}], "%s：不退费、不再扣、不重抽，待选清掉" % k)
		t.check(inst != null and not AffixRefresh.held(inst), "%s：保护摘掉" % k)
		t.eq(AffixRefresh.canon(ItemAffixes.of(inst)["rolls"]), rolls_before, "%s：词条停在提交前（没覆盖任何一位）" % k)
		var disk := MetaSave.read(items, g.meta_path, GameFlow.load_meta_rules())
		t.eq([disk.funds, disk.dust, disk.process_ops, disk.process_pending, AffixRefresh.canon(ItemAffixes.of(disk.warehouse.get_item(u))["rolls"])],
			[920, 960, 1, {}, rolls_before], "%s：磁盘同样" % k)
		S.cleanup(SLOT)


## QA-Refresh-Pending 复测退回：两根同快照的金杖（B 先刷第 3 位留旧，已锁 2；A 再付费刷第 3 位）。
## 凭据（操作号 + 完整报价）绑在 A 身上：待选改指 B、A 的凭据被删、凭据操作号不符 —— 读档后都判冲突，换新拒绝零变化；
## 留旧：清待选、两件都不挂保护、词条都停在提交前、不退不扣。对照（没改）：换新只写到 A
static func run_pending_hold(t: TestCase) -> void:
	t.begin("P05-4 · QA-Refresh-Pending（复测退回）：同快照两件，付费凭据绑在目标上；改指向 / 删凭据 / 凭据操作号不符 → 只许留旧，两件都不动")
	var c := _content()
	var bad := {
		"待选改指同快照的 B": func(f: GameFlow, _a: int, b: int) -> void: f.meta.process_pending["uid"] = b,
		"A 的凭据被删": func(f: GameFlow, a: int, _b: int) -> void: f.meta.warehouse.get_item(a).state.erase(AffixRefresh.HOLD_KEY),
		"A 的凭据操作号改成 8": func(f: GameFlow, a: int, _b: int) -> void: (f.meta.warehouse.get_item(a).state[AffixRefresh.HOLD_KEY] as Dictionary)["op"] = 8,
		"A 的凭据挪到 B、待选改指 B（报价仍写 A）": func(f: GameFlow, a: int, b: int) -> void:
			var ia := f.meta.warehouse.get_item(a)
			f.meta.warehouse.get_item(b).state[AffixRefresh.HOLD_KEY] = ia.state[AffixRefresh.HOLD_KEY]
			ia.state.erase(AffixRefresh.HOLD_KEY)
			f.meta.process_pending["uid"] = b,
	}
	for order in ["A 在前", "B 在前"]:
		for k in [""] + bad.keys():
			_hold_case(t, c, bad, String(k), String(order))


## 一组：仓库顺序 [param order]（反过来再验，防按首件命中），改坏方式 [param k]（空 = 对照）
static func _hold_case(t: TestCase, c: TestSupport.Content, bad: Dictionary, k: String, order: String) -> void:
	var items := c.items
	var tag: String = (k if k != "" else "对照") + "（%s）" % order
	var sa := _staff(items, ["flat", "pct", "edge"])
	var sb := _staff(items, ["flat", "pct", "edge"])
	var f := _flow(c, [sa, sb] if order == "A 在前" else [sb, sa])
	var a: int = sa.uid
	var b: int = sb.uid
	t.eq(f.meta.warehouse.items()[0].uid, a if order == "A 在前" else b, "%s：仓库首件" % tag)
	t.eq(f.refresh_affix(b, 2, String(AffixRefresh.plan(f.meta, b, 2, items)["key"])), "", "%s：B 先刷第 3 位" % tag)
	t.eq(f.choose_refresh(1, false), "", "%s：B 留旧（B 已锁 2）" % tag)
	t.eq(f.refresh_affix(a, 2, String(AffixRefresh.plan(f.meta, a, 2, items)["key"])), "", "%s：A 再刷第 3 位" % tag)
	t.eq(AffixRefresh.canon(ItemAffixes.of(f.meta.warehouse.get_item(a))), AffixRefresh.canon(ItemAffixes.of(f.meta.warehouse.get_item(b))), "%s：A、B 快照一样" % tag)
	var rolls_a := AffixRefresh.canon(ItemAffixes.of(f.meta.warehouse.get_item(a))["rolls"])
	var rolls_b := AffixRefresh.canon(ItemAffixes.of(f.meta.warehouse.get_item(b))["rolls"])
	var new_id := String((f.meta.process_pending["new"] as Dictionary)["id"])
	if k != "":
		(bad[k] as Callable).call(f, a, b)
	t.check(f.save_meta(), "%s：存档" % tag)
	var g := S.flow(c, SLOT, 0.0, null, true)
	var ia := g.meta.warehouse.get_item(a)
	var ib := g.meta.warehouse.get_item(b)
	if k == "":
		t.eq([AffixRefresh.pending_why(g.meta, items), AffixRefresh.held(ia), AffixRefresh.held(ib)], ["", true, false], "%s：对得上，保护在 A 不在 B" % tag)
		t.eq(g.choose_refresh(2, true), "", "对照：换新")
		t.eq([String(((ItemAffixes.of(ia)["rolls"] as Array)[2] as Dictionary)["id"]), AffixRefresh.canon(ItemAffixes.of(ib)["rolls"])], [new_id, rolls_b], "对照：只写到 A，B 不动")
		t.eq([AffixRefresh.held(ia), AffixRefresh.held(ib)], [false, false], "对照：结清后两件都不挂保护")
		S.cleanup(SLOT)
		return
	t.eq(ib.state.has(AffixRefresh.HOLD_KEY), k.begins_with("A 的凭据挪到 B"), "%s：读档不给 B 补挂凭据（只有被挪过去的那份）" % tag)
	t.eq(ia.state.has(AffixRefresh.HOLD_KEY), not (k.begins_with("A 的凭据挪到 B") or k == "A 的凭据被删"), "%s：读档不给 A 补挂凭据" % tag)
	t.eq(AffixRefresh.pending_why(g.meta, items), UiText.t("refresh.pending_bad"), "%s：读档后判冲突" % tag)
	var snap := AffixRefresh.canon([_snap(g, a), _snap(g, b)])
	t.eq(g.choose_refresh(2, true), UiText.t("refresh.pending_bad"), "%s：换新拒绝" % tag)
	t.eq(AffixRefresh.canon([_snap(g, a), _snap(g, b)]), snap, "%s：拒绝后两件零变化" % tag)
	t.eq([g.sell_item(a), AffixRefresh.held(ia)], [-1, true], "%s：真正付费的 A 卖不掉（凭据或只防卖的临时保护）" % tag)
	t.eq(AffixRefresh.canon([_snap(g, a), _snap(g, b)]), snap, "%s：卖 A 被拒后零变化" % tag)
	# 留旧写失败：待选和所有件上的保护都回原样
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(g.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "%s：挡住写入" % tag)
	t.eq(g.choose_refresh(2, false), UiText.t("refresh.save_failed"), "%s：留旧写失败：撤回" % tag)
	t.eq(AffixRefresh.canon([_snap(g, a), _snap(g, b)]), snap, "%s：写失败后待选与两件保护原样" % tag)
	t.eq(DirAccess.remove_absolute(tmp), OK, "%s：撤去故障" % tag)
	t.eq(g.choose_refresh(2, false), "", "%s：留旧收尾" % tag)
	t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops, g.meta.process_pending], [840, 920, 2, {}], "%s：不退不扣不重抽，待选清掉" % tag)
	t.eq([AffixRefresh.held(ia), AffixRefresh.held(ib)], [false, false], "%s：两件都不挂保护" % tag)
	t.eq([AffixRefresh.canon(ItemAffixes.of(ia)["rolls"]), AffixRefresh.canon(ItemAffixes.of(ib)["rolls"])], [rolls_a, rolls_b], "%s：两件词条都停在提交前" % tag)
	var disk := MetaSave.read(items, g.meta_path, GameFlow.load_meta_rules())
	t.eq([disk.process_pending, AffixRefresh.canon(ItemAffixes.of(disk.warehouse.get_item(a))["rolls"]), AffixRefresh.canon(ItemAffixes.of(disk.warehouse.get_item(b))["rolls"])],
		[{}, rolls_a, rolls_b], "%s：磁盘同样" % tag)
	S.cleanup(SLOT)


## 兼容 4e677a130 付费的旧待选（凭据是整数操作号）：完整报价对得上、全仓库只有这一件挂整数凭据 → 读档后照常能换新（写到这件）；
## 早期 a358653f7 旧档（待选没有完整报价）：原件整数凭据唯一、快照与记录对得上 → 也保留换新（裁决 2026-12-15）；
## 两件都挂整数凭据（分不清）、无报价且待选改指同快照的 B、无报价且两件都挂 → 只许留旧。都不从待选编号补挂凭据
static func run_pending_legacy_hold(t: TestCase) -> void:
	t.begin("P05-4 · 旧档兼容：整数凭据唯一（有无完整报价）→ 保留换新；整数凭据不唯一 / 无报价改指别件 → 只许留旧")
	var c := _content()
	for k in ["唯一整数凭据", "两件都挂整数凭据", "待选没有完整报价", "无报价且改指 B", "无报价且两件都挂"]:
		var sa := _staff(c.items, ["flat", "pct", "edge"])
		var sb := _staff(c.items, ["flat", "pct", "edge"])
		var f := _flow(c, [sb, sa])
		var a := sa.uid
		var b := sb.uid
		t.eq(f.refresh_affix(a, 2, String(AffixRefresh.plan(f.meta, a, 2, c.items)["key"])), "", "%s：A 付费刷第 3 位" % k)
		var new_id := String((f.meta.process_pending["new"] as Dictionary)["id"])
		var rolls_a := AffixRefresh.canon(ItemAffixes.of(sa)["rolls"])
		sa.state[AffixRefresh.HOLD_KEY] = 1     # 4e677a130 的写法
		if k == "两件都挂整数凭据" or k == "无报价且两件都挂":
			sb.state[AffixRefresh.HOLD_KEY] = 1
		if k.begins_with("待选没有") or k.begins_with("无报价"):
			f.meta.process_pending.erase("key")
		if k == "无报价且改指 B":
			f.meta.process_pending["uid"] = b
		t.check(f.save_meta(), "%s：存档" % k)
		var g := S.flow(c, SLOT, 0.0, null, true)
		var ia := g.meta.warehouse.get_item(a)
		var ib := g.meta.warehouse.get_item(b)
		t.eq(ib.state.has(AffixRefresh.HOLD_KEY), k.ends_with("两件都挂整数凭据") or k == "无报价且两件都挂", "%s：读档不给 B 补挂凭据" % k)
		t.eq(g.sell_item(a), -1, "%s：付费的 A 卖不掉" % k)
		if k == "唯一整数凭据" or k == "待选没有完整报价":
			t.eq(AffixRefresh.pending_why(g.meta, c.items), "", "%s：对得上" % k)
			t.eq(g.choose_refresh(1, true), "", "%s：保留已付的换新权" % k)
			t.eq(String(((ItemAffixes.of(ia)["rolls"] as Array)[2] as Dictionary)["id"]), new_id, "%s：新条写到 A" % k)
			t.eq([AffixRefresh.held(ia), AffixRefresh.held(ib), g.meta.funds, g.meta.dust], [false, false, 920, 960], "%s：结清、不重扣" % k)
			S.cleanup(SLOT)
			continue
		var why := UiText.t("refresh.pending_lost" if k == "无报价且改指 B" else "refresh.pending_bad")     # 改指的 B 没刷过：快照就对不上
		t.eq(AffixRefresh.pending_why(g.meta, c.items), why, "%s：判冲突" % k)
		t.eq(g.choose_refresh(1, true), why, "%s：换新拒绝" % k)
		t.eq(g.choose_refresh(1, false), "", "%s：留旧收尾" % k)
		t.eq([AffixRefresh.canon(ItemAffixes.of(ia)["rolls"]), AffixRefresh.held(ia), AffixRefresh.held(ib), g.meta.funds, g.meta.dust, g.meta.process_pending],
			[rolls_a, false, false, 920, 960, {}], "%s：词条不变、保护摘掉、不退不扣" % k)
		S.cleanup(SLOT)


## QA-Refresh-Legacy 复测退回（f3b18945e）：早期无报价旧档必须有独立证据 —— 仓库里按定义 + 完整付费后快照（含锁位）只筛得出待选那一件，
## 已付记录成立。同快照的克隆 B（不挂保护）、凭据移给 B 并改指 B、删已付、已付为负、凭据缺失、空报价键 → 只许留旧，A 不变、不退不扣。
## 唯一匹配时：费率改了也沿用已付结果；写失败零变化可重试；结清后重放、重进都只结清一次
static func run_pending_legacy_proof(t: TestCase) -> void:
	t.begin("P05-4 · 无报价旧档的独立证据：同快照克隆 / 移挂改指 / 已付缺失或为负 / 凭据缺失 / 空报价键 → 只许留旧；唯一匹配：变费率、写失败、重放只结清一次")
	var c := _content()
	for k in ["同快照克隆 B", "移挂改指 B", "删除已付", "已付为负", "凭据缺失", "空报价键", "棋盘同号副本"]:
		var sa := _staff(c.items, ["flat", "pct", "edge"])
		var sb := _staff(c.items, ["flat", "pct", "edge"])
		var f := _flow(c, [sa, sb])
		var a := sa.uid
		var b := sb.uid
		t.eq(f.refresh_affix(a, 2, String(AffixRefresh.plan(f.meta, a, 2, c.items)["key"])), "", "%s：A 付费刷第 3 位" % k)
		var rolls_a := AffixRefresh.canon(ItemAffixes.of(sa)["rolls"])
		sa.state[AffixRefresh.HOLD_KEY] = 1     # a358653f7 的写法：整数凭据、待选不存 key
		f.meta.process_pending.erase("key")
		if k.ends_with("B"):
			sb.state[ItemAffixes.KEY] = (ItemAffixes.of(sa) as Dictionary).duplicate(true)     # 定义、来源、锁位 2、词条都和 A 付费后一样
		if k == "移挂改指 B":
			sa.state.erase(AffixRefresh.HOLD_KEY)
			sb.state[AffixRefresh.HOLD_KEY] = 1
			f.meta.process_pending["uid"] = b
		elif k == "删除已付":
			f.meta.process_pending.erase("paid")
		elif k == "已付为负":
			(f.meta.process_pending["paid"] as Dictionary)["funds"] = -1
		elif k == "凭据缺失":
			sa.state.erase(AffixRefresh.HOLD_KEY)
		elif k == "空报价键":
			f.meta.process_pending["key"] = ""
		elif k == "棋盘同号副本":     # 复测退回：同快照、同编号的副本去掉保护放进局外棋盘
			var copy := ItemInstance.from_dict(sa.to_dict(), c.items)
			copy.state.erase(AffixRefresh.HOLD_KEY)
			f.meta.board = GridInventory.new(Vector2i(8, 6))
			t.check(f.meta.board.try_add(copy) and copy.uid == a, "%s：棋盘上放同编号副本" % k)
		t.check(f.save_meta(), "%s：存档" % k)
		var g := S.flow(c, SLOT, 0.0, null, true)
		var ia := g.meta.warehouse.get_item(a)
		var ib := g.meta.warehouse.get_item(b)
		var why := UiText.t("refresh.pending_bad")
		t.eq(AffixRefresh.pending_why(g.meta, c.items), why, "%s：证据不成立" % k)
		t.eq(g.choose_refresh(1, true), why, "%s：换新拒绝" % k)
		t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops, AffixRefresh.canon(ItemAffixes.of(ia)["rolls"])], [920, 960, 1, rolls_a], "%s：拒绝换新零变化" % k)
		t.eq(g.choose_refresh(1, false), "", "%s：留旧收尾" % k)
		t.eq([AffixRefresh.canon(ItemAffixes.of(ia)["rolls"]), AffixRefresh.held(ia), AffixRefresh.held(ib), g.meta.funds, g.meta.dust, g.meta.process_pending],
			[rolls_a, false, false, 920, 960, {}], "%s：A 仍是原条、保护摘掉、不退不扣" % k)
		S.cleanup(SLOT)
	# 唯一匹配：变费率、写失败、重放
	var one := _staff(c.items, ["flat", "pct", "edge"])
	var f1 := _flow(c, [one])
	t.eq(f1.refresh_affix(one.uid, 2, String(AffixRefresh.plan(f1.meta, one.uid, 2, c.items)["key"])), "", "唯一一件：付费刷第 3 位")
	var neu: Dictionary = (f1.meta.process_pending["new"] as Dictionary).duplicate()
	one.state[AffixRefresh.HOLD_KEY] = 1
	f1.meta.process_pending.erase("key")
	t.check(f1.save_meta(), "唯一一件：存档")
	var g1 := S.flow(c, SLOT, 0.0, null, true)
	var keep := ItemAffixes.rules()
	var dear := keep.duplicate(true)
	((dear["process"] as Dictionary)[AffixRefresh.KIND] as Dictionary)["4"] = {"funds": 999, "dust": 999}
	ItemAffixes.set_rules_for_test(dear)
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(g1.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "挡住写入")
	var before := _snap(g1, one.uid)
	t.eq(g1.choose_refresh(1, true), UiText.t("refresh.save_failed"), "写失败：撤回")
	t.eq(_snap(g1, one.uid), before, "写失败：零变化")
	t.eq(DirAccess.remove_absolute(tmp), OK, "撤去故障")
	t.eq(g1.choose_refresh(1, true), "", "重试：换新")
	ItemAffixes.set_rules_for_test(keep)
	var row: Dictionary = (ItemAffixes.of(g1.meta.warehouse.get_item(one.uid))["rolls"] as Array)[2]
	t.eq([String(row["id"]), int(row["value"]), g1.meta.funds, g1.meta.dust, g1.meta.process_ops], [String(neu["id"]), int(neu["value"]), 920, 960, 1], "沿用已存新条、费率改了也不重算不补扣")
	t.eq(g1.choose_refresh(1, true), UiText.t("refresh.no_pending"), "重放：没有待选")
	var h1 := S.flow(c, SLOT, 0.0, null, true)
	t.eq([h1.meta.funds, h1.meta.dust, h1.meta.process_ops, h1.meta.process_pending, AffixRefresh.held(h1.meta.warehouse.get_item(one.uid))], [920, 960, 1, {}, false], "重进：只结清一次")
	S.cleanup(SLOT)


## 对照：棋盘副本换成别的编号 → 编号唯一，无报价旧档照常换新
static func run_pending_legacy_board_other(t: TestCase) -> void:
	t.begin("P05-4 · 无报价旧档对照：棋盘上同快照副本换别的编号 → 原件照常换新、只结清一次")
	var c := _content()
	var sa := _staff(c.items, ["flat", "pct", "edge"])
	var f := _flow(c, [sa])
	t.eq(f.refresh_affix(sa.uid, 2, String(AffixRefresh.plan(f.meta, sa.uid, 2, c.items)["key"])), "", "付费刷第 3 位")
	var new_id := String((f.meta.process_pending["new"] as Dictionary)["id"])
	sa.state[AffixRefresh.HOLD_KEY] = 1
	f.meta.process_pending.erase("key")
	var copy := ItemInstance.from_dict(sa.to_dict(), c.items)
	copy.state.erase(AffixRefresh.HOLD_KEY)
	copy.uid = sa.uid + 100
	f.meta.board = GridInventory.new(Vector2i(8, 6))
	t.check(f.meta.board.try_add(copy), "棋盘放别的编号的副本")
	t.check(f.save_meta(), "存档")
	var g := S.flow(c, SLOT, 0.0, null, true)
	t.eq(g.meta.uid_count(sa.uid), 1, "原件编号唯一")
	t.eq(g.choose_refresh(1, true), "", "换新")
	t.eq([String(((ItemAffixes.of(g.meta.warehouse.get_item(sa.uid))["rolls"] as Array)[2] as Dictionary)["id"]), g.meta.funds, g.meta.dust], [new_id, 920, 960], "新条写到仓库原件、不重扣")
	S.cleanup(SLOT)


## QA-Process-Session：同一个 GameFlow 两个存档位各放同编号同快照的金杖。档 1 取报价 → load_slot(2) 提交、1→2→1 提交都过期，
## 两档零变化、磁盘不动；回档 1 重新报价照常付费出待选
static func run_process_session(t: TestCase) -> void:
	t.begin("P05-4 · QA-Process-Session：刷新报价换档、1→2→1 后提交都过期，零变化；重新报价照常")
	var c := _content()
	var slots := SaveSlots.new("user://test_p05_refresh_slots")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	for n in [1, 2]:
		ItemInstance.reset_uid_counter()
		var m := GameFlow.new_meta(c.meta_rules)
		m.funds = 1000
		m.dust = 1000
		m.warehouse.try_add(_staff(c.items, ["flat", "pct", "edge"]), true)
		slots.ensure_dir(n)
		t.eq(MetaSave.write(m, slots.meta_path(n)), OK, "写好存档位 %d" % n)
	var f := S.flow(c, "p05_refresh_slots")
	f.slots = slots
	f.use_slot(1)
	var q := String(AffixRefresh.plan(f.meta, 1, 2, c.items)["key"])
	t.eq(String(AffixRefresh.plan(f.meta, 1, 2, c.items)["why"]), "", "档 1 能刷")
	for back in [2, 1]:
		f.load_slot(back)
		var before := _snap(f, 1)
		var disk := FileAccess.get_file_as_bytes(slots.meta_path(back))
		t.eq(f.refresh_affix(1, 2, q), UiText.t("process.expired"), "切到档 %d 交档 1 读档时的报价：过期" % back)
		t.eq([_snap(f, 1), FileAccess.get_file_as_bytes(slots.meta_path(back))], [before, disk], "档 %d 零变化、磁盘不动" % back)
	t.eq(f.refresh_affix(1, 2, String(AffixRefresh.plan(f.meta, 1, 2, c.items)["key"])), "", "档 1 重新报价：付费")
	t.eq([f.meta.funds, f.meta.dust, f.meta.process_ops, f.meta.process_pending.is_empty()], [920, 960, 1, false], "扣一次、出待选")
	t.eq(int(MetaSave.read(c.items, slots.meta_path(2), c.meta_rules).funds), 1000, "档 2 磁盘始终没扣")
	for n in range(1, SaveSlots.COUNT + 1):
		slots.remove(n)
	S.cleanup("p05_refresh_slots")


## B10：同一件刷新前后卖价、炼化所得一样（刷新费不进回收额）；全程账 = 起始 − 实付 + 实际回收；多扣一次或多发一份都会被判出来
static func run_b10(t: TestCase) -> void:
	t.begin("P05-4 · B10：刷新前后出售、炼化回收不变；账 = 起始 − 费用 + 回收（独立手算）；多扣费、多发回收各一个反例")
	var c := _content()
	var items := c.items
	for exit in ["sell", "dissolve"]:
		var staff := _staff(items, ["flat", "pct", "edge"])
		var f := _flow(c, [staff])
		var u := staff.uid
		var sell0 := MetaState.sell_price_of(staff)
		var dis0: Dictionary = Alchemy.preview(f.meta, [u], 0.5, null, items)
		var fee: Array = FEES[4]
		var rounds := 3
		for i in rounds:
			t.eq(f.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, items)["key"])), "", "%s · 第 %d 次付费" % [exit, i + 1])
			t.eq(f.choose_refresh(i + 1, i % 2 == 0), "", "%s · 第 %d 次选择" % [exit, i + 1])
		t.eq(MetaState.sell_price_of(staff), sell0, "%s · 刷了 %d 次：卖价不变" % [exit, rounds])
		t.eq(AffixRefresh.canon(Alchemy.preview(f.meta, [u], 0.5, null, items)), AffixRefresh.canon(dis0), "%s · 刷了 %d 次：炼化所得不变" % [exit, rounds])
		var funds_before := f.meta.funds
		var dust_before := f.meta.dust
		if exit == "sell":
			t.eq(f.meta.sell_item(u), sell0, "卖掉：进账 = 刷新前的卖价")
		else:
			Alchemy.dissolve(f.meta, [u], null, items)
		var hand_funds := 1000 - rounds * int(fee[0]) + (sell0 if exit == "sell" else 0)     # 炼化只给尘（preview 的 funds 是同件卖价，作对照用）
		var hand_dust := 1000 - rounds * int(fee[1]) + (0 if exit == "sell" else int(dis0["dust"]))
		t.eq([f.meta.funds, f.meta.dust], [hand_funds, hand_dust], "%s · 全程账 = 起始 − %d 次费用 + 回收（手算）" % [exit, rounds])
		t.check(f.meta.funds - funds_before >= 0 and f.meta.dust - dust_before >= 0, "%s · 回收这一步不扣钱" % exit)
		t.check(not _b10_ok(hand_funds, hand_dust, f.meta.funds - 1, f.meta.dust), "%s · 反例：多扣 1 金被判出" % exit)
		t.check(not _b10_ok(hand_funds, hand_dust, f.meta.funds, f.meta.dust + 1), "%s · 反例：多发 1 尘被判出" % exit)
		t.check(_b10_ok(hand_funds, hand_dust, f.meta.funds, f.meta.dust), "%s · 实际账通过判定" % exit)
		S.cleanup(SLOT)


static func _b10_ok(hand_funds: int, hand_dust: int, funds: int, dust: int) -> bool:
	return funds == hand_funds and dust == hand_dust


static func run_edges(t: TestCase) -> void:
	t.begin("P05-4 · 不进刷新的：不在仓库、没有词条、旧品质、词条记录坏、限定条；老档没有字段按从未加工读；保护标记只留在待选目标上")
	var c := _content()
	var items := c.items
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.funds = 1000
	m.dust = 1000
	var away := _staff(items, ["flat"])
	t.eq(String(AffixRefresh.plan(m, away.uid, 0, items)["why"]), UiText.t("refresh.no_item"), "不在仓库（待入库、局内）：不刷")
	var bare := ItemInstance.create(items.get_def(STAFF), 0)
	m.warehouse.try_add(bare, true)
	t.eq(String(AffixRefresh.plan(m, bare.uid, 0, items)["why"]), UiText.t("refresh.no_affix"), "没有词条：不刷")
	var old := _staff(items, ["flat"])
	old.set_quality(1)
	m.warehouse.try_add(old, true)
	t.eq(String(AffixRefresh.plan(m, old.uid, 0, items)["why"]), UiText.t("refresh.legacy"), "旧品质：不刷")
	var broken := _staff(items, ["flat", "pct"])
	ItemAffixes.of(broken)[AffixRefresh.LOCK_KEY] = 5
	m.warehouse.try_add(broken, true)
	t.eq(String(AffixRefresh.plan(m, broken.uid, 0, items)["why"]), UiText.t("refresh.bad_data"), "锁位越界：记录读不懂，不刷")
	var r := ItemAffixes.load_rules(ItemAffixes.PATH).duplicate(true)
	r["candidates"]["edge"]["exclusive"] = true
	ItemAffixes.set_rules_for_test(r)
	var special := _staff(items, ["flat", "edge"])
	m.warehouse.try_add(special, true)
	t.eq(String(AffixRefresh.plan(m, special.uid, 1, items)["why"]), UiText.t("refresh.special"), "来源独占的那一条：普通加工不碰")
	t.check(not _ids(AffixRefresh.plan(m, special.uid, 0, items)["cands"]).has("edge"), "独占的也不会被刷出来")
	ItemAffixes.set_rules_for_test(ItemAffixes.load_rules(ItemAffixes.PATH))
	var d := m.to_dict()
	t.check(not d.has("process_ops") and not d.has("process_pending"), "从未加工：不写键（老档逐字节不变）")
	var back := MetaState.from_dict(d, items, GameFlow.load_meta_rules())
	t.eq([back.process_ops, back.process_pending], [0, {}], "老档没有字段：按从未加工读")
	var stray := _staff(items, ["flat", "pct"])
	stray.state[AffixRefresh.HOLD_KEY] = 7
	m.warehouse.try_add(stray, true)
	var back2 := MetaState.from_dict(m.to_dict(), items, GameFlow.load_meta_rules())
	t.check(not back2.warehouse.get_item(stray.uid).state.has(AffixRefresh.HOLD_KEY), "没有待选却挂着保护：读档时摘掉")
