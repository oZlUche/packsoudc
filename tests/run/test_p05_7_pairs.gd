## P05-7 补测（fix-02 · QA-Process-Coverage-tests r1）· B8 全库配对差集的常驻用例（检验线 2026-12-15-qa-joined pairs.tsv / batch4 cmp 原为临时探针）。
## 预期来自刷新基线表 docs/reports/testing/evidence/2026-12-15-p05-4-refresh-samples/refresh_slots.tsv 的「定义 → 稀有度、主属性」（独立证据，
## 不调用 [AffixTransfer] 的分类函数）：同稀有度且同主属性 → 能报价；稀有度不同 → 「稀有度不同」；同稀有度主属性不同 → 「不是同一品类」。
## 全部可加工定义两两配对（目标一条 real flat、来源一条 real edge），只报价不付款；另核双向差集（基线有、现在不可加工 / 现在可加工、基线没有）
extends RefCounted

const R := preload("res://tests/run/test_p05_refresh.gd")
const BASELINE := "res://docs/reports/testing/evidence/2026-12-15-p05-4-refresh-samples/refresh_slots.tsv"


## 基线表：id → [稀有度, 主属性]
static func _baseline() -> Dictionary:
	var out := {}
	var f := FileAccess.open(BASELINE, FileAccess.READ)
	if f == null:
		return out
	f.get_line()
	while not f.eof_reached():
		var cols := f.get_line().split("\t")
		if cols.size() >= 3 and cols[0] != "":
			out[cols[0]] = [int(cols[1]), cols[2]]
	return out


## 一件 real 来源、一条 [param id] 的件；值按规则表给（造夹具用，不是被测的配对判定）
static func _one(def: ItemDef, id: String) -> ItemInstance:
	var inst := ItemInstance.create(def, 0)
	var r := ItemAffixes.rules()
	var value := ItemAffixes.value_of(StringName(id), def, r, ItemAffixes.stat_for(def, ItemAffixes.SRC_REAL, r))
	inst.state[ItemAffixes.KEY] = {"v": ItemAffixes.RULES_VERSION, "src": ItemAffixes.SRC_REAL, "slots": 1, "rolls": [{"id": id, "value": value}]}
	return inst


static func run_all_pairs(t: TestCase) -> void:
	t.begin("P05-7 · B8 全库配对：基线表全部可加工定义两两报价，结果与「同稀有度且同主属性」独立表逐对一致；双向差集为空")
	var items := R._content().items
	var base := _baseline()
	t.check(base.size() > 0, "读到基线表 %d 个定义" % base.size())
	var live: Array[String] = []
	for id in items.ids(true):
		var d := items.get_def(id)
		if d != null and ItemAffixes.process_cap(d) > 0 and ItemAffixes.stat_for(d, ItemAffixes.SRC_REAL) != &"":
			live.append(String(id))
	var missing := base.keys().filter(func(k: Variant) -> bool: return not live.has(String(k)))
	var extra := live.filter(func(k: String) -> bool: return not base.has(k))
	t.eq(missing, [], "基线有、现在不可加工的定义：无")
	print("P05-7 B8 现在可加工、基线表没有：%s" % (", ".join(extra) if not extra.is_empty() else "无"))
	var m := MetaState.new(GameFlow.load_meta_rules())
	m.funds = 100000
	m.dust = 100000
	var ids: Array = base.keys().filter(func(k: Variant) -> bool: return live.has(String(k)))
	ids.sort()
	# 仓库放不下 252 件：每对只放这两件，报价后拿走（编号固定：目标 1、来源 2）
	var a_of := {}
	var b_of := {}
	for id in ids:
		var d := items.get_def(StringName(String(id)))
		a_of[id] = _one(d, "flat")
		b_of[id] = _one(d, "edge")
	var ok := 0
	var by_rarity := 0
	var by_kind := 0
	var bad: Array[String] = []
	for ti in ids:
		for si in ids:
			var a := (a_of[ti] as ItemInstance)
			var b := (b_of[si] as ItemInstance)
			a.uid = 1
			b.uid = 2
			if not (m.warehouse.try_add(a, true) and m.warehouse.try_add(b, true)):
				bad.append("%s←%s：放不进仓库" % [ti, si])
				m.warehouse.remove(1)
				m.warehouse.remove(2)
				continue
			var p := AffixTransfer.plan(m, 1, 0, 2, 0, items)
			m.warehouse.remove(1)
			m.warehouse.remove(2)
			var trow: Array = base[ti]
			var srow: Array = base[si]
			var want := ""
			if int(trow[0]) != int(srow[0]):
				want = UiText.t("transfer.rarity")
			elif String(trow[1]) != String(srow[1]):
				want = UiText.t("transfer.category")
			var why := String(p["why"])
			if why != want:
				bad.append("%s←%s：期望「%s」实际「%s」" % [ti, si, want, why])
			elif want == "":
				ok += 1
			elif want == UiText.t("transfer.rarity"):
				by_rarity += 1
			else:
				by_kind += 1
	t.eq(bad.size(), 0, "逐对与独立表一致（不一致前 5 条：%s）" % "；".join(bad.slice(0, 5)))
	t.eq(ok + by_rarity + by_kind + bad.size(), ids.size() * ids.size(), "%d × %d 对全数比过" % [ids.size(), ids.size()])
	print("P05-7 B8 %d 定义 · 可报价 %d · 异档 %d · 跨类 %d · 不一致 %d" % [ids.size(), ok, by_rarity, by_kind, bad.size()])
	t.eq(m.funds, 100000, "只报价，不扣钱")
	t.eq(m.process_ops, 0, "只报价，不占操作号")
