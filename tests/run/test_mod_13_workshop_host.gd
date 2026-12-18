## MOD-13 工作台开关接线：[Mod11WorkshopSwitches] 解析接进 GameFlow 的报价、提交、待选恢复与铁匠铺入口（[method GameFlow.workshop]）。
## A1：每个键关掉时，入口（[method GameFlow.process_open] / [method GameFlow.craft_listed]）、报价包装与直调提交同判，拒时什么都不动；
## 旧名 items.affix_lock 并到 workshop.first_lock；开发覆盖只能关。A2：「刷新付清 → 关新刷新 → 存退选定 → 补槽可用 → 禁转移」及逆序，
## 核库存、钱、尘、实例、重发和旧档（开发覆盖不进存档）
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const F := preload("res://tests/run/test_p05_fill.gd")
const X := preload("res://tests/run/test_p05_transfer.gd")
const K := preload("res://tests/run/test_p05_craft.gd")
const SW := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")
const A2 := preload("res://tests/run/test_mod_11_workshop_a2.gd")


static func _world() -> Dictionary:
	return A2._world()


static func _bytes(f: GameFlow) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(f.meta_path)


static func _reload() -> GameFlow:
	return S.flow(R._content(), R.SLOT, 0.0, null, true)


static func run_overrides(t: TestCase) -> void:
	t.begin("MOD-13 · 开发覆盖读取：只取 workshop.*；旧名 items.affix_lock 并到首次锁位，两名同在任一合法「关」就关；坏值照规则；只能关")
	var f := GameFlow.new()
	t.eq(f.workshop_overrides(), {}, "没有覆盖：空")
	f.workshop_dev = {"workshop.fill": false, "map.camp": false, "items.sets": false}
	t.eq(f.workshop_overrides(), {"workshop.fill": false}, "别的模块键不进工作台")
	var cases := [
		[{"items.affix_lock": false}, false, "只有旧名关：关"],
		[{"items.affix_lock": true}, true, "只有旧名开：开"],
		[{SW.FIRST_LOCK: true, "items.affix_lock": false}, false, "新开旧关：关"],
		[{SW.FIRST_LOCK: false, "items.affix_lock": true}, false, "新关旧开：关"],
		[{SW.FIRST_LOCK: "no", "items.affix_lock": false}, false, "新名坏值、旧名关：关"],
		[{SW.FIRST_LOCK: "no"}, true, "只有坏值：照规则（开）"],
		[{"items.affix_lock": "no"}, true, "旧名坏值：不算"],
	]
	for c in cases:
		f.workshop_dev = c[0]
		t.eq(f.workshop_on(SW.FIRST_LOCK), c[1], c[2])
	f.workshop_dev = {SW.REFRESH: true, SW.tier_key(1): true}
	var closed := ItemAffixes.load_rules(ItemAffixes.PATH).duplicate(true)
	closed["process_open"] = {"refresh": false, "fill": true, "transfer": true}
	ItemAffixes.set_rules_for_test(closed)
	t.check(not f.process_open(AffixRefresh.KIND) and not f.workshop_on(SW.REFRESH), "原配置关、覆盖写开：照旧关（只能关）")
	ItemAffixes.set_rules_for_test(ItemAffixes.load_rules(ItemAffixes.PATH))
	t.check(f.process_open(AffixRefresh.KIND), "原配置重开：开")
	f.workshop_dev = {SW.REFRESH: false}
	t.check(not f.process_open(AffixRefresh.KIND) and f.process_open(AffixFill.KIND), "覆盖关刷新：只关刷新")
	f.workshop_dev = {}
	t.check(f.process_open(AffixRefresh.KIND), "去掉覆盖：回来（不留缓存）")


static func run_closed_each(t: TestCase) -> void:
	t.begin("MOD-13 A1 · 逐个关刷新 / 补一条 / 转移：入口收起、报价写「暂未开放」、拿开着时的报价直调也拒且什么都不动；其余照常；重开报价同前")
	var closed := UiText.t("process.closed")
	for key in [SW.REFRESH, SW.FILL, SW.TRANSFER]:
		var w := _world()
		var f: GameFlow = w["f"]
		var qr := String(f.refresh_quote(int(w["staff"]), 2)["key"])
		var qf := String(f.fill_quote(int(w["axe"]))["key"])
		var qt := String(f.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["key"])
		t.check(qr != "" and qf != "" and qt != "", "%s：开着时三份报价都有" % key)
		f.workshop_dev = {key: false}
		var kind := String(SW.PROCESS[key])
		t.eq([f.process_open(kind), ItemAffixes.process_open(kind)], [false, true], "%s 关：入口按开关收起，原表没改" % key)
		var before := X._snap(f)
		var bytes := _bytes(f)
		var quote_why := ""
		var why := ""
		if key == SW.REFRESH:
			quote_why = String(f.refresh_quote(int(w["staff"]), 2)["why"])
			why = f.refresh_affix(int(w["staff"]), 2, qr)
		elif key == SW.FILL:
			quote_why = String(f.fill_quote(int(w["axe"]))["why"])
			why = String(f.fill_affix(int(w["axe"]), qf)["why"])
		else:
			quote_why = String(f.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["why"])
			why = String(f.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt)["why"])
		t.eq([quote_why, why], [closed, closed], "%s 关：报价与直调同一句「暂未开放」" % key)
		t.eq([X._snap(f), _bytes(f) == bytes], [before, true], "%s 关：余额、计数、待选、仓库、磁盘都没动" % key)
		if key != SW.FILL:
			t.eq(String(f.fill_affix(int(w["axe"]), String(f.fill_quote(int(w["axe"]))["key"]))["why"]), "", "%s 关：补一条照常" % key)
		if key != SW.TRANSFER:
			t.eq(String(f.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, String(f.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["key"]))["why"]), "", "%s 关：转移照常" % key)
		if key != SW.REFRESH:
			t.eq(f.refresh_affix(int(w["staff"]), 2, String(f.refresh_quote(int(w["staff"]), 2)["key"])), "", "%s 关：刷新照常" % key)
		S.cleanup(R.SLOT)
	var w2 := _world()
	var f2: GameFlow = w2["f"]
	var q0 := String(f2.fill_quote(int(w2["axe"]))["key"])
	f2.workshop_dev = {SW.FILL: false}
	t.eq(String(f2.fill_quote(int(w2["axe"]))["key"]), "", "关着：没有指纹")
	f2.workshop_dev = {}
	t.eq(String(f2.fill_quote(int(w2["axe"]))["key"]), q0, "重开：报价和关之前一样")
	t.eq(String(f2.fill_affix(int(w2["axe"]), q0)["why"]), "", "重开：同一份报价成交")
	S.cleanup(R.SLOT)


static func run_first_lock(t: TestCase) -> void:
	t.begin("MOD-13 A1 · 首次锁位关（新名或旧名）：无锁件报价单列「首次锁定位暂未开放」、无指纹，先于钱尘原因；直调拒且不动；已锁件换位「只能刷新已锁定的位置」，原位只收刷新费")
	for dev in [{SW.FIRST_LOCK: false}, {"items.affix_lock": false}]:
		var w := _world()
		var f: GameFlow = w["f"]
		var u := int(w["staff"])
		var q := String(f.refresh_quote(u, 2)["key"])
		f.workshop_dev = dev
		t.check(f.process_open(AffixRefresh.KIND), "%s：刷新入口仍开" % str(dev))
		var p := f.refresh_quote(u, 2)
		t.eq([String(p["why"]), String(p["key"]), String(p["why_code"])], [UiText.t("refresh.first_lock_off"), "", SW.WHY_DEV_OFF], "%s：单列首次锁位原因，没指纹，诊断码留着" % str(dev))
		var before := X._snap(f)
		var bytes := _bytes(f)
		t.eq(f.refresh_affix(u, 2, q), UiText.t("refresh.first_lock_off"), "%s：开着时的报价直调也拒（同一句）" % str(dev))
		t.eq([X._snap(f), _bytes(f) == bytes], [before, true], "%s：什么都没动" % str(dev))
		var funds := f.meta.funds
		f.meta.funds = 0
		t.eq(String(f.refresh_quote(u, 2)["why"]), UiText.t("refresh.first_lock_off"), "%s：钱不够时也先说首次锁位" % str(dev))
		f.meta.funds = funds
		var inst := f.meta.warehouse.get_item(u)
		(inst.state[ItemAffixes.KEY] as Dictionary)[AffixRefresh.LOCK_KEY] = 2
		f.save_meta()
		var other := String(f.refresh_quote(u, 1)["why"])
		t.eq(other, UiText.t("refresh.locked_other") % 3, "%s：已锁第 3 条，换第 2 条：标出原位" % str(dev))
		t.check(other.contains("只能刷新已锁定的位置") or UiText.lang != "zh", "%s：定稿文案" % str(dev))
		t.eq(f.refresh_affix(u, 1, "x"), other, "%s：换位直调同一句" % str(dev))
		var dust := f.meta.dust
		t.eq(f.refresh_affix(u, 2, String(f.refresh_quote(u, 2)["key"])), "", "%s：原位刷新成" % str(dev))
		t.eq([funds - f.meta.funds, dust - f.meta.dust, f.meta.process_ops, AffixRefresh.lock_of(inst)], [80, 40, 1, 2], "%s：只收刷新费 80 金 40 尘，锁位不变" % str(dev))
		S.cleanup(R.SLOT)
	t.eq(UiText.TEXT["refresh.first_lock_off"]["en"], "First slot locking is unavailable.", "英文定稿")


static func run_pending(t: TestCase) -> void:
	t.begin("MOD-13 A1 · 待选未结：补一条、转移报价与直调都写「请先选定上次刷新的词条」；关刷新后原样重交不重扣、换槽拒；结清一次并落盘，再结清拒")
	var w := _world()
	var f: GameFlow = w["f"]
	var u := int(w["staff"])
	var q := String(f.refresh_quote(u, 2)["key"])
	var qf0 := String(f.fill_quote(int(w["axe"]))["key"])
	var qt0 := String(f.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["key"])
	t.eq(f.refresh_affix(u, 2, q), "", "开着付了一次")
	var pend := f.meta.process_pending.duplicate(true)
	var waiting := UiText.t("fill.pending")
	t.eq([String(f.fill_quote(int(w["axe"]))["why"]), String(f.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["why"])], [waiting, waiting], "补一条、转移报价：先选待选")
	t.eq([String(f.fill_affix(int(w["axe"]), qf0)["why"]), String(f.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt0)["why"])], [waiting, waiting], "拿付款前的报价直调：同一句")
	f.workshop_dev = {SW.REFRESH: false}
	var paid := X._snap(f)
	var bytes := _bytes(f)
	t.eq(f.refresh_affix(u, 2, q), "", "关着原样重交：按已付处理")
	t.eq([X._snap(f), _bytes(f) == bytes], [paid, true], "不重抽不重扣、磁盘没动")
	t.eq(f.refresh_affix(u, 1, q), UiText.t("process.closed"), "换一槽：关着拒")
	t.eq(f.choose_refresh(int(pend["op"]), true), "", "关着也能换新结清")
	var after := X._snap(f)
	t.check(f.choose_refresh(int(pend["op"]), true) != "", "再结清：拒")
	t.eq(X._snap(f), after, "再结清什么都没动")
	var g := _reload()
	t.check(g.meta.process_pending.is_empty() and String((ItemAffixes.of(g.meta.warehouse.get_item(u))["rolls"] as Array)[2]["id"]) == String((pend["new"] as Dictionary)["id"]), "已落盘：重读后没有待选，第 3 条是新条")
	S.cleanup(R.SLOT)


static func run_tier_off(t: TestCase) -> void:
	t.begin("MOD-13 A1 · 关绿档：标准制作清单、报价、直调同判（直调写「这一档没开」，什么都不动）；白档照做；去掉覆盖绿照做")
	var c := R._content()
	var f := R._flow(c, [])
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 100000
	f.meta.dust = 100000
	var white := A2._tier_recipe(f.items, 0)
	var green := A2._tier_recipe(f.items, 1)
	t.check(white != null and green != null, "白、绿各找到一张")
	for rec in [white, green]:
		if rec.tech != &"":
			f.meta.tech_levels[String(rec.tech)] = rec.tech_level
		f.meta.facility_levels[Smithy.ID] = maxi(int(f.meta.facility_levels.get(Smithy.ID, 1)), maxi(rec.level, 1))
	f.save_meta()
	var qg := StandardCraft.quote_key(f.craft_quote(green, StandardCraft.MODE_DUST))
	f.workshop_dev = {SW.tier_key(1): false}
	t.eq([f.craft_listed(green), f.craft_listed(white), StandardCraft.listed(green, f.items)], [false, true, true], "绿不在开放清单（原表没改），白在")
	t.eq(String(f.craft_quote(green, StandardCraft.MODE_DUST)["why"]), UiText.t("craft.tier_off"), "绿报价：这一档没开")
	var before := X._snap(f)
	var bytes := _bytes(f)
	t.eq(f.standard_craft(green.id, StandardCraft.MODE_DUST, qg), UiText.t("craft.tier_off"), "绿直调（开着时的报价）：同一句")
	t.eq([X._snap(f), _bytes(f) == bytes, f.meta.craft_ops], [before, true, 0], "绿：什么都没动")
	t.eq(f.standard_craft(white.id, StandardCraft.MODE_DUST, StandardCraft.quote_key(f.craft_quote(white, StandardCraft.MODE_DUST))), "", "白：照做")
	f.workshop_dev = {}
	t.eq(f.standard_craft(green.id, StandardCraft.MODE_DUST, StandardCraft.quote_key(f.craft_quote(green, StandardCraft.MODE_DUST))), "", "去掉覆盖：绿照做")
	S.cleanup(R.SLOT)


## A2 正序：刷新付清 → 关新刷新 → 存退选定 → 补槽可用 → 禁转移
static func run_chain(t: TestCase) -> void:
	t.begin("MOD-13 A2 · 刷新付清 → 关新刷新 → 存退选定 → 补槽可用 → 禁转移：每步核钱、尘、实例、重发；开关不进存档")
	var w := _world()
	var f: GameFlow = w["f"]
	var u := int(w["staff"])
	var uids := _uids(f)
	var funds := f.meta.funds
	var dust := f.meta.dust
	var q := String(f.refresh_quote(u, 2)["key"])
	t.eq(f.refresh_affix(u, 2, q), "", "1 刷新付清")
	t.eq([funds - f.meta.funds, dust - f.meta.dust, f.meta.process_ops], [80, 40, 1], "1 扣 80 金 40 尘，操作号 1")
	var pend := f.meta.process_pending.duplicate(true)
	f.workshop_dev = {SW.REFRESH: false}
	t.eq([f.process_open(AffixRefresh.KIND), f.refresh_affix(u, 2, q)], [false, ""], "2 关新刷新：原样重交仍认")
	t.eq([funds - f.meta.funds, f.meta.process_ops], [80, 1], "2 重交不重扣")
	t.check(not FileAccess.get_file_as_string(f.meta_path).contains("workshop."), "2 开关不进存档")
	var g := _reload()     # 存退：重新读档（开发覆盖是这次进程的，换了流程要重设）
	g.workshop_dev = {SW.REFRESH: false}
	t.eq(g.meta.process_pending.get("op", -1), pend["op"], "3 读档后待选还在")
	t.eq(String(g.refresh_quote(u, 1)["why"]), UiText.t("process.closed"), "3 新刷新：关")
	t.eq(g.choose_refresh(int(pend["op"]), false), "", "3 选定（留旧）")
	t.eq([g.meta.funds, g.meta.dust, g.meta.process_ops, g.meta.process_pending.is_empty()], [funds - 80, dust - 40, 1, true], "3 留旧也不退费，待选清掉")
	t.check(g.choose_refresh(int(pend["op"]), false) != "", "3 再选：拒")
	var qf := String(g.fill_quote(int(w["axe"]))["key"])
	t.check(qf != "", "4 补槽可用：有指纹")
	var fill := g.fill_affix(int(w["axe"]), qf)
	t.eq(String(fill["why"]), "", "4 补一条成")
	t.eq(String(g.fill_affix(int(w["axe"]), qf)["why"]) != "", true, "4 同一报价重发：不再成交")
	var after_fill := [g.meta.funds, g.meta.dust, g.meta.process_ops, g.meta.fill_ops]
	t.eq(after_fill, [funds - 80 - 20, dust - 40 - 10, 2, 1], "4 补一条扣 20 金 10 尘（绿），计数各一")
	var qt := String(g.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["key"])
	g.workshop_dev = {SW.REFRESH: false, SW.TRANSFER: false}
	var before := X._snap(g)
	t.eq([String(g.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["why"]), String(g.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt)["why"])],
		[UiText.t("process.closed"), UiText.t("process.closed")], "5 禁转移：报价与直调都拒")
	t.eq(X._snap(g), before, "5 来源件还在、什么都没动")
	t.eq(_uids(g), uids, "实例：全程没多没少（uid 不变）")
	var h := _reload()
	t.eq([h.meta.funds, h.meta.dust, h.meta.process_ops, h.meta.fill_ops, h.meta.transfer_ops], [funds - 100, dust - 50, 2, 1, 0], "重读：落盘一致")
	S.cleanup(R.SLOT)


## A2 逆序：禁转移 → 补槽可用 → 存退 → 刷新付清 → 关新刷新 → 选定 → 重开转移
static func run_chain_reverse(t: TestCase) -> void:
	t.begin("MOD-13 A2 · 逆序：禁转移 → 补槽 → 存退 → 刷新付清 → 关新刷新 → 选定；重开转移照做")
	var w := _world()
	var f: GameFlow = w["f"]
	var u := int(w["staff"])
	var uids := _uids(f)
	var funds := f.meta.funds
	var dust := f.meta.dust
	var qt := String(f.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["key"])
	f.workshop_dev = {SW.TRANSFER: false}
	t.eq(String(f.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt)["why"]), UiText.t("process.closed"), "1 禁转移：拒")
	t.eq(String(f.fill_affix(int(w["axe"]), String(f.fill_quote(int(w["axe"]))["key"]))["why"]), "", "2 补一条成")
	var g := _reload()
	g.workshop_dev = {SW.TRANSFER: false}
	t.eq([g.meta.funds, g.meta.dust, g.meta.fill_ops], [funds - 20, dust - 10, 1], "3 存退：补一条已落盘")
	var q := String(g.refresh_quote(u, 2)["key"])
	t.eq(g.refresh_affix(u, 2, q), "", "4 刷新付清")
	var op := int(g.meta.process_pending["op"])
	g.workshop_dev = {SW.TRANSFER: false, SW.REFRESH: false}
	t.eq(g.refresh_affix(u, 2, q), "", "5 关新刷新：原样重交仍认")
	t.eq([g.meta.funds, g.meta.process_ops], [funds - 100, 2], "5 不重扣")
	t.eq(g.choose_refresh(op, true), "", "6 换新结清")
	t.check(g.choose_refresh(op, true) != "", "6 再结清：拒")
	g.workshop_dev = {SW.REFRESH: false}
	var qt2 := String(g.transfer_quote(int(w["kite"]), 1, int(w["steel"]), 1)["key"])
	t.check(qt2 != "" and qt2 != qt, "7 重开转移：新报价（操作号变了，旧的作废）")
	t.check(String(g.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt)["why"]) != "", "7 旧报价：拒")
	t.eq(String(g.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt2)["why"]), "", "7 新报价：转移成")
	var left := uids.duplicate()
	left.erase(int(w["steel"]))
	t.eq(_uids(g), left, "实例：只少了被转移整件消耗的来源")
	S.cleanup(R.SLOT)


static func run_old_save(t: TestCase) -> void:
	t.begin("MOD-13 A2 · 旧档：没有任何工作台键的存档照读，默认全开；关开关后存档字节里也没有工作台键")
	var w := _world()
	var f: GameFlow = w["f"]
	var g := _reload()
	for key in SW.keys():
		t.check(g.workshop_on(key), "%s 默认开" % key)
	g.workshop_dev = {SW.FILL: false, SW.FIRST_LOCK: false}
	g.save_meta()
	t.check(not FileAccess.get_file_as_string(g.meta_path).contains("workshop"), "存档里没有工作台键")
	t.check(_reload().workshop_on(SW.FILL), "再读：开关没跟着存档走")
	t.check(f != null, "原流程在")
	S.cleanup(R.SLOT)


static func _uids(f: GameFlow) -> Array:
	var out: Array = []
	for raw in f.meta.warehouse.items():
		out.append((raw as ItemInstance).uid)
	out.sort()
	return out
