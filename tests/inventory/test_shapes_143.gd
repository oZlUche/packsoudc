## 143（作者定）：装备改成异形格子（护手、锤头、弓把、肩甲、裙摆……），主数值按格数等比加；皮背包 3×3，开局都放得下
extends RefCounted

## 改过的那几件：id → [原格数, 原主数值]（每格的强度不变：新值 = 原值 × 新格数 ÷ 原格数，四舍五入）
const BEFORE := {
	&"shortsword": [2, 5], &"cleaver": [2, 5], &"bloodletter": [2, 6], &"scimitar": [3, 7], &"festering_blade": [3, 9],
	&"longsword": [3, 12], &"tibia_violence": [4, 15], &"warhammer": [3, 30],
	&"shortbow": [3, 6], &"longbow": [4, 8], &"blessed_longbow": [4, 10],
	&"leather_armor": [4, 70], &"plate_cuirass": [9, 157.5], &"blessed_shield": [4, 6],     # 388：护甲上限 ×3.5（每格强度照旧比）
}
## 作者（2026-10-12）把这两件改成了笔直的长条（1×3、1×4）：仍守「每格强度不变」，但不再要求是异形
## v7.55：皮甲收成 3×2 整块（护甲都要能放进一个 3×3 包），也不再要求异形
## 武器重绘后，弦在格内，装箭点在弦外。两把短刃仍按 143 / 403 等比例换算。
const REFIT := {
	&"bloodletter": Vector2i(1,3), &"festering_blade": Vector2i(1,3),
	&"shortbow": Vector2i(2,3), &"longbow": Vector2i(2,4), &"blessed_longbow": Vector2i(2,5),
}
const STRAIGHT := [&"shortsword", &"longsword", &"leather_armor"]
const MAIN_STATS := [&"damage", &"max_armor", &"block"]
## 279 重新定过数的（短剑降白 7、战锤 36、弓改装填后只打四成基础）：形状照查，数值不再按 143 的格数比
## 366：板甲收到 8 格、护甲 50 不变（高稀有度的护甲更「密」）
const RETUNED := [&"shortsword", &"warhammer", &"shortbow", &"longbow", &"blessed_longbow", &"plate_cuirass"]


static func run_scaled_by_cells(t: TestCase) -> void:
	t.begin("143 · 改过的装备：按新版轮廓验格形，主数值 ÷ 格数和原来一样（四舍五入以内）")
	var c := TestSupport.load_content()
	for id in BEFORE:
		var def := c.items.get_def(id)
		t.check(def != null, "%s 在库里" % id)
		if def == null:
			continue
		var box := def.shape.size_rotated(0)
		var cells := def.cell_count()
		if REFIT.has(id):
			t.check(box == REFIT[id] and cells == box.x * box.y, "%s 改为实心 %s" % [id, REFIT[id]])
		elif not STRAIGHT.has(id):
			t.check(cells < box.x * box.y, "%s 是异形（%d 格，外框 %d×%d）" % [Names.of(def), cells, box.x, box.y])
		var stat := &""
		for k in MAIN_STATS:
			if def.combat.base_stats.has(k):
				stat = k
				break
		if RETUNED.has(id):
			continue
		var was: Array = BEFORE[id]
		var want := floori(float(was[1]) * cells / float(was[0]) + 0.5)
		if stat == &"damage":
			want = floori(want * 1.2 + 0.5)     # 403：武器伤害 ×1.2（在 143 的格数比之后再取整）
		t.eq(int(def.combat.base_stats[stat]), want, "%s 的%s：%d × %d / %d" % [Names.of(def), Glossary.stat_name(stat), was[1], cells, was[0]])


## 两把单手剑只收短护手，保留原始伤害和价格。
static func run_short_guards(t: TestCase) -> void:
	t.begin("单手剑 · 护手收在一列内，不缩剑身，不变更战斗效果")
	var c := TestSupport.load_content()
	for sample in [[&"mithril_sword", 38, 450], [&"imperial_sword", 89, 1200]]:
		var def := c.items.get_def(sample[0])
		t.check(def != null, "%s 在库里" % sample[0])
		if def == null:
			continue
		t.eq(def.shape.size_rotated(0), Vector2i(1, 4), "竖放护手不占相邻列")
		t.eq(def.shape.size_rotated(1), Vector2i(4, 1), "横放护手不占相邻行")
		t.eq(def.cell_count(), 4, "四格实心")
		t.eq(int(def.combat.base_stats[&"damage"]), sample[1], "保留伤害")
		t.eq(ItemValue.of(def), sample[2], "保留价值")
		t.eq(ItemWeight.of(def), 16, "收短金属护手减两重")

static func run_kits_fit(t: TestCase) -> void:
	t.begin("143 · 皮背包 3×3；两个皮背包的开局预设全部放得下（没有落到地上的）")
	var c := TestSupport.load_content()
	var bag := c.items.get_def(&"bag_leather")
	t.eq(bag.cell_count(), 9, "皮背包 9 格")
	for l in GameFlow.load_loadouts():
		var kit: Array[StringName] = []
		var has_bag := false
		for id in (l as LoadoutDef).items:
			kit.append(StringName(id))
			var d := c.items.get_def(StringName(id))
			if d != null and d.is_bag:
				has_bag = true
		if not has_bag:
			kit.push_front(&"bag_leather")
			kit.push_front(&"bag_leather")
		var s := RunState.start(c.chapter, 5, c.items, c.enemies, c.sets, kit)
		var left := s.storage.items().size() if s != null else -1
		if left > 0:     # START-01：出征页会换几种先后把整套重摆（KitLayout），照它的办法再摆一遍
			var all: Array[ItemInstance] = []
			for it: ItemInstance in s.board.items() + s.storage.items():
				if not it.def.is_bag:
					all.append(it)
			for it in all:
				if s.board.has_item(it.uid):
					s.board.remove(it.uid)
			left = KitLayout.lay(s.board, all).size()
		t.check(left == 0, "%s：全进了包（地上 %d 件）" % [l.id, left])
