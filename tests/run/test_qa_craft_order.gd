## QA-Craft-Order（main docs/collaboration/qa/未解决区/QA-Craft-Order.md）：标准制作存盘失败撤回后，仓库的枚举顺序和置入序号要和提交前一样 ——
## 旧打造接口（[method GameFlow.forge] 不给 picks）按仓库顺序取料（[method Smithy.slot_picks]），顺序乱了会改扣同价的另一件（硬木板）。
## 三组对照：正常打造 / 写入失败撤回后直接打造 / 撤回后重读再打造，都该扣木料 4、6 号位那两件、留下硬木板；另查立即重试、显式选料、锁定物、报价、资金、重复出售
extends RefCounted

const C := preload("res://tests/run/test_p05_craft.gd")
const B := preload("res://tests/run/test_p05_purple_batch.gd")
const S := preload("res://tests/run/flow_support.gd")
const P00 := preload("res://tests/run/test_p00_baseline.gd")
const SLOT := "qa_craft_order"
const GRAND := &"smith_grand_magus_staff"
## 仓库按这个顺序加（排查单步骤 1）：锁住的紫晶柱、紫晶柱、秘银锭、铁木枝、秘银锭、铁木枝、硬木板
const STOCK := [&"amethyst_pillar", &"amethyst_pillar", &"mithril_ingot", &"ironwood_branch", &"mithril_ingot", &"ironwood_branch", &"hardwood_plank"]


## 备好的局外档，存一次盘；返回 [flow, 按加入顺序的 7 件]
static func _setup(c: TestSupport.Content) -> Array:
	var f := S.flow(c, SLOT, 0.0)
	f.smith_recipes = SmithRecipeDef.load_all()
	if f.meta_rules == null:
		f.meta_rules = GameFlow.load_meta_rules()
	f.meta = B._ready(String(GRAND))
	f.meta.funds = 10000
	f.meta.dust = 10000
	var got: Array = []
	for id in STOCK:
		got.append(C._add(f.meta, f.items, id))
	(got[0] as ItemInstance).set_locked(true)
	f.save_meta()
	return [f, got]


## 读回同一个局外档的新会话（设施等级不随档读：照原样补回）
static func _reload(c: TestSupport.Content) -> GameFlow:
	var g := S.flow(c, SLOT, 0.0, null, true)
	g.smith_recipes = SmithRecipeDef.load_all()
	if g.meta_rules == null:
		g.meta_rules = GameFlow.load_meta_rules()
	_levels(g.meta)
	return g


static func _order(m: MetaState) -> Array:
	return m.warehouse.items().map(func(i: ItemInstance) -> Array: return [i.uid, String(i.def.id), i.placed_seq])


static func _ids(m: MetaState) -> Array:
	var out: Array = m.warehouse.items().map(func(i: ItemInstance) -> int: return i.uid)
	out.sort()
	return out


## 挡住局外档写入，做一次全真料标准制作，撤去故障。返回制作结果
static func _fail_once(t: TestCase, f: GameFlow, k: String) -> String:
	var tmp := ProjectSettings.globalize_path(AtomicFile.tmp_path(f.meta_path))
	t.eq(DirAccess.make_dir_recursive_absolute(tmp), OK, "%s：挡住局外档写入" % k)
	var rec := SmithRecipeDef.find(f.smith_recipes, GRAND)
	var why := f.standard_craft(GRAND, StandardCraft.MODE_REAL, StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_REAL, f.items)))     # B9：玩家确认要带报价
	t.eq(DirAccess.remove_absolute(tmp), OK, "%s：撤去故障" % k)
	_levels(f.meta)     # 撤回走 MetaState.from_dict：测试没给科技表，设施等级不随档读（测试替身），照原样补回
	return why


static func _levels(m: MetaState) -> void:
	var ready := B._ready(String(GRAND))
	m.facility_levels = ready.facility_levels.duplicate()
	m.tech_levels = ready.tech_levels.duplicate()


## 打造后仓库里还剩哪几件原料（按加入序号 0–6）
static func _left(m: MetaState, stock: Array) -> Array:
	var out: Array = []
	for i in stock.size():
		if m.warehouse.has_item((stock[i] as ItemInstance).uid):
			out.append(i)
	return out


static func run_three_groups(t: TestCase) -> void:
	t.begin("QA-Craft-Order · 三组对照：正常打造 / 写入失败撤回后直接打造 / 撤回后重读再打造（旧接口不给 picks）—— 都扣两根铁木枝（序号 3、5）、留下硬木板（序号 6）和锁住的紫晶柱")
	var c := P00._content()
	# 期望（独立于实际）：木头格 2 件按仓库顺序取铁木枝 3、5；宝石格 1 颗、锁住的 0 不算 → 1；秘银锭 2、4 都扣。剩 0（锁住）和 6（硬木板）
	var want_left := [0, 6]
	# A 对照：正常打造
	var a := _setup(c)
	var fa: GameFlow = a[0]
	t.eq(fa.forge(GRAND), "", "A 对照：旧接口打造")
	t.eq(_left(fa.meta, a[1]), want_left, "A 对照：剩锁住的紫晶柱和硬木板")
	# B 实验：写入失败撤回后直接打造
	var b := _setup(c)
	var fb: GameFlow = b[0]
	var before_order := _order(fb.meta)
	var before_state := C._state(fb.meta)
	t.eq(_fail_once(t, fb, "B"), UiText.t("craft.save_failed"), "B：写入失败，撤回")
	t.eq(_order(fb.meta), before_order, "B：仓库枚举顺序和置入序号回到提交前")
	t.eq(C._state(fb.meta), before_state, "B：金、尘、仓库账、制作次数回到提交前")
	t.eq(fb.forge(GRAND), "", "B：撤回后同一会话旧接口打造")
	t.eq(_left(fb.meta, b[1]), want_left, "B：同样剩锁住的紫晶柱和硬木板（修复前改扣硬木板）")
	var disk := MetaSave.read(fb.items, fb.meta_path, fb.meta_rules)
	t.check(disk != null and disk.warehouse.has_item((b[1][6] as ItemInstance).uid) and not disk.warehouse.has_item((b[1][5] as ItemInstance).uid), "B：读回磁盘，硬木板还在、第二根铁木枝扣了")
	# C 实验：撤回后重读再打造
	var cc := _setup(c)
	var fc: GameFlow = cc[0]
	t.eq(_fail_once(t, fc, "C"), UiText.t("craft.save_failed"), "C：写入失败，撤回")
	var g := _reload(c)
	t.eq(g.forge(GRAND), "", "C：重读后旧接口打造")
	t.eq(_left(g.meta, cc[1]), want_left, "C：同样剩锁住的紫晶柱和硬木板")
	S.cleanup(SLOT)


static func run_retry_and_explicit(t: TestCase) -> void:
	t.begin("QA-Craft-Order · 撤回后：立即重试按同一份报价扣同几件；显式选硬木板照选；锁住的不动；报价、资金不变；撤回的原物只能卖一次")
	var c := P00._content()
	var s := _setup(c)
	var f: GameFlow = s[0]
	var stock: Array = s[1]
	var rec := SmithRecipeDef.find(f.smith_recipes, GRAND)
	var q := StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_REAL, f.items))
	var funds := f.meta.funds
	t.eq(_fail_once(t, f, "重试"), UiText.t("craft.save_failed"), "写入失败，撤回")
	t.eq(StandardCraft.quote_key(StandardCraft.plan(f.meta, rec, StandardCraft.MODE_REAL, f.items)), q, "撤回后报价和提交前一样")
	t.eq(f.meta.funds, funds, "撤回后资金不变")
	t.check((stock[0] as ItemInstance).is_locked_by_player() and f.meta.warehouse.has_item((stock[0] as ItemInstance).uid), "锁住的紫晶柱还在、还锁着")
	t.eq(f.standard_craft(GRAND, StandardCraft.MODE_REAL, q), "", "立即重试：用原报价提交成功")
	t.eq(_left(f.meta, stock), [0, 6], "立即重试：扣铁木枝 3、5，留锁住的紫晶柱和硬木板")
	t.eq(funds - f.meta.funds, rec.funds, "立即重试：只扣一次工钱 %d" % rec.funds)
	# 显式选料：撤回后点名硬木板 + 一根铁木枝
	var s2 := _setup(c)
	var f2: GameFlow = s2[0]
	var st2: Array = s2[1]
	t.eq(_fail_once(t, f2, "显式"), UiText.t("craft.save_failed"), "显式组：写入失败，撤回")
	var picks := {"slot:0": [(st2[6] as ItemInstance).uid, (st2[3] as ItemInstance).uid], "slot:1": [(st2[1] as ItemInstance).uid],
		"mithril_ingot": [(st2[2] as ItemInstance).uid, (st2[4] as ItemInstance).uid]}
	t.eq(f2.forge(GRAND, {}, picks), "", "显式组：点名硬木板 + 铁木枝 3 打造")
	t.eq(_left(f2.meta, st2), [0, 5], "显式组：照点名扣，剩锁住的紫晶柱和铁木枝 5")
	# 重复出售：撤回放回的原物卖一次成功，再卖失败
	var s3 := _setup(c)
	var f3: GameFlow = s3[0]
	var st3: Array = s3[1]
	t.eq(_fail_once(t, f3, "出售"), UiText.t("craft.save_failed"), "出售组：写入失败，撤回")
	var uid := (st3[3] as ItemInstance).uid
	var got := f3.sell_item(uid)
	t.check(got >= 0, "出售组：撤回的铁木枝卖得掉（%d 金）" % got)
	t.eq(f3.sell_item(uid), -1, "出售组：同一件再卖：不行")
	t.eq(_ids(f3.meta).has(uid), false, "出售组：仓库里没有它了")
	S.cleanup(SLOT)
