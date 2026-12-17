## MOD-11 A2：候选宿主接真实 GameFlow（刷新 / 结清 / 补一条 / 转移 / 标准制作 / 铁匠铺）。
## 回退套件（test_p05_rollback）照旧；这里逐个关：拒时余额、计数、待选、仓库每件、磁盘全不动；重开后同一份报价照旧；
## 关之前付了的待选照样结清一次；首次锁位关了只拦无锁件，已锁件原位照常（照扣刷新费）。
extends RefCounted

const S := preload("res://tests/run/flow_support.gd")
const R := preload("res://tests/run/test_p05_refresh.gd")
const F := preload("res://tests/run/test_p05_fill.gd")
const X := preload("res://tests/run/test_p05_transfer.gd")
const K := preload("res://tests/run/test_p05_craft.gd")
const SW := preload("res://core/meta/mod_11/mod11_workshop_switches.gd")
const H := preload("res://core/meta/mod_11/mod11_workshop_host.gd")


static func _world() -> Dictionary:
	var c := R._content()
	var items := c.items
	var staff := R._staff(items, ["flat", "pct", "edge"])
	var axe := F._bare(items, F.GREEN)
	var kite := X._shield(items, X.KITE, [["flat", 1], ["edge", 1]])
	var steel := X._shield(items, X.STEEL, [["flat", 1], ["room", 2]])
	var f := R._flow(c, [staff, axe, kite, steel])
	return {"c": c, "f": f, "staff": staff.uid, "axe": axe.uid, "kite": kite.uid, "steel": steel.uid}


static func _bytes(f: GameFlow) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(f.meta_path)


static func run_default_is_raw(t: TestCase) -> void:
	t.begin("MOD-11 A2 · 默认（无覆盖）：宿主和直接调原服务结果一样")
	var w := _world()
	var f: GameFlow = w["f"]
	var host := H.new(f)
	var g := host.gates(int(w["staff"]), 2)
	t.check(bool(g["refresh"]["ok"]) and bool(g["fill"]["ok"]) and bool(g["transfer"]["ok"]), "三项都能发起")
	for tier in SW.TIERS:
		t.check(bool(g["tiers"][tier]["ok"]), "第 %d 档开" % tier)
	var qf := AffixFill.plan(f.meta, int(w["axe"]), f.items)
	t.eq(String(host.fill_affix(int(w["axe"]), String(qf["key"]))["why"]), "", "补一条：成")
	var qt := X._quote(f, int(w["kite"]), 1, int(w["steel"]), 1)
	t.eq(String(host.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, String(qt["key"]))["why"]), "", "转移：成")
	var u := int(w["staff"])
	var funds := f.meta.funds
	t.eq(host.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, f.items)["key"])), "", "首次刷新：成，锁第 3 条")
	t.eq([funds - f.meta.funds, AffixRefresh.lock_of(f.meta.warehouse.get_item(u))], [80, 2], "扣 80 金，锁位 2")
	S.cleanup(R.SLOT)


static func run_closed_each(t: TestCase) -> void:
	t.begin("MOD-11 A2 · 开发覆盖逐个关刷新 / 补一条 / 转移：拿开着时的报价也拒，什么都不动；其余照常；去掉覆盖后报价和关之前一样")
	for key in [SW.REFRESH, SW.FILL, SW.TRANSFER]:
		var w := _world()
		var f: GameFlow = w["f"]
		var items := f.items
		var qr := String(AffixRefresh.plan(f.meta, int(w["staff"]), 2, items)["key"])
		var qf := String(AffixFill.plan(f.meta, int(w["axe"]), items)["key"])
		var qt := String(X._quote(f, int(w["kite"]), 1, int(w["steel"]), 1)["key"])
		var host := H.new(f, {key: false})
		var before := X._snap(f)
		var bytes := _bytes(f)
		var why := ""
		if key == SW.REFRESH:
			why = host.refresh_affix(int(w["staff"]), 2, qr)
		elif key == SW.FILL:
			why = String(host.fill_affix(int(w["axe"]), qf)["why"])
		else:
			why = String(host.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, qt)["why"])
		t.eq(why, H.PREFIX + SW.WHY_DEV_OFF, "%s 关：拿开着时的报价也拒，原因 dev_off" % key)
		t.eq(X._snap(f), before, "%s 关：余额、计数、待选、仓库每件都没动" % key)
		t.eq(_bytes(f), bytes, "%s 关：磁盘没动" % key)
		var others := {}     # 其余入口各用现报价（报价绑操作号，前一笔成交后旧报价就过期了）
		if key != SW.FILL:
			others["fill"] = String(host.fill_affix(int(w["axe"]), String(AffixFill.plan(f.meta, int(w["axe"]), items)["key"]))["why"])
		if key != SW.TRANSFER:
			others["transfer"] = String(host.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, String(X._quote(f, int(w["kite"]), 1, int(w["steel"]), 1)["key"]))["why"])
		if key != SW.REFRESH:
			others["refresh"] = host.refresh_affix(int(w["staff"]), 2, String(AffixRefresh.plan(f.meta, int(w["staff"]), 2, items)["key"]))
		for k in others:
			t.eq(others[k], "", "%s 关：%s 照常" % [key, k])
		S.cleanup(R.SLOT)
	# 去掉覆盖：同一件的报价和关之前一样
	var w2 := _world()
	var f2: GameFlow = w2["f"]
	var q0 := String(AffixFill.plan(f2.meta, int(w2["axe"]), f2.items)["key"])
	t.eq(String(H.new(f2, {SW.FILL: false}).fill_affix(int(w2["axe"]), q0)["why"]), H.PREFIX + SW.WHY_DEV_OFF, "关着拒")
	t.eq(String(AffixFill.plan(f2.meta, int(w2["axe"]), f2.items)["key"]), q0, "重开：报价和关之前一样")
	t.eq(String(H.new(f2).fill_affix(int(w2["axe"]), q0)["why"]), "", "重开：同一份报价成交")
	S.cleanup(R.SLOT)


static func run_first_lock(t: TestCase) -> void:
	t.begin("MOD-11 A2 · 首次锁位关：无锁件刷新拒且不扣；已锁件原位刷新照常、扣刷新费；已锁件换位拒")
	var w := _world()
	var f: GameFlow = w["f"]
	var u := int(w["staff"])
	var host := H.new(f, {SW.FIRST_LOCK: false})
	var before := X._snap(f)
	var bytes := _bytes(f)
	t.eq(host.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, f.items)["key"])), H.PREFIX + SW.WHY_DEV_OFF, "无锁件：拒")
	t.eq([X._snap(f), _bytes(f) == bytes], [before, true], "无锁件：什么都没动，磁盘没动")
	var inst := f.meta.warehouse.get_item(u)
	(inst.state[ItemAffixes.KEY] as Dictionary)[AffixRefresh.LOCK_KEY] = 2
	f.save_meta()
	t.eq(host.refresh_affix(u, 1, String(AffixRefresh.plan(f.meta, u, 1, f.items)["key"])), H.PREFIX + "slot_change", "已锁第 3 条：换第 2 条拒")
	var funds := f.meta.funds
	var dust := f.meta.dust
	t.eq(host.refresh_affix(u, 2, String(AffixRefresh.plan(f.meta, u, 2, f.items)["key"])), "", "已锁件原位：成")
	t.eq([funds - f.meta.funds, dust - f.meta.dust, f.meta.process_ops], [80, 40, 1], "扣刷新费 80 金 40 尘，操作号 1")
	S.cleanup(R.SLOT)


static func run_pending_settles_once(t: TestCase) -> void:
	t.begin("MOD-11 A2 · 开着付了一次刷新，然后关刷新：原样重交不重扣；新加工都拒（待选未结）；结清一次并落盘；再结清拒；结清后刷新仍拒")
	var w := _world()
	var f: GameFlow = w["f"]
	var u := int(w["staff"])
	var q := String(AffixRefresh.plan(f.meta, u, 2, f.items)["key"])
	t.eq(H.new(f).refresh_affix(u, 2, q), "", "开着付了")
	var pend := f.meta.process_pending.duplicate(true)
	var host := H.new(f, {SW.REFRESH: false})
	var paid := X._snap(f)
	t.eq(host.refresh_affix(u, 2, q), "", "关着原样重交：交给原服务按已付处理")
	t.eq(X._snap(f), paid, "不重抽不重扣")
	t.eq(host.refresh_affix(u, 1, q), H.PREFIX + SW.WHY_DEV_OFF, "换一槽：拒（关）")
	var qf := String(AffixFill.plan(f.meta, int(w["axe"]), f.items)["key"])
	t.eq(String(host.fill_affix(int(w["axe"]), qf)["why"]), H.PREFIX + "pending", "补一条：待选未结，拒")
	t.eq(String(host.transfer_affix(int(w["kite"]), 1, int(w["steel"]), 1, "x")["why"]), H.PREFIX + "pending", "转移：待选未结，拒")
	t.eq(X._snap(f), paid, "都没动")
	t.check(bool(host.gates(u, 2)["settle"]["ok"]), "结清资格：有")
	t.eq(host.choose_refresh(int(pend["op"]), true), "", "关着也能换新")
	t.check(f.meta.process_pending.is_empty(), "待选清掉")
	var after := X._snap(f)
	t.check(host.choose_refresh(int(pend["op"]), true) != "", "再结清：原服务拒")
	t.eq(X._snap(f), after, "再结清什么都没动")
	var g := S.flow(R._content(), R.SLOT, 0.0, null, true)
	var back := g.meta.warehouse.get_item(u)
	t.check(g.meta.process_pending.is_empty() and String((ItemAffixes.of(back)["rolls"] as Array)[2]["id"]) == String((pend["new"] as Dictionary)["id"]), "已落盘：重读后没有待选，第 3 条是新条")
	t.eq(H.new(g, {SW.REFRESH: false}).refresh_affix(u, 2, String(AffixRefresh.plan(g.meta, u, 2, g.items)["key"])), H.PREFIX + SW.WHY_DEV_OFF, "结清后再刷新：拒")
	S.cleanup(R.SLOT)


static func _tier_recipe(items: ItemDatabase, rarity: int) -> SmithRecipeDef:
	for id in K.WHITE_GREEN:
		var rec := K._recipe(id)
		if rec != null and items.get_def(rec.output) != null and items.get_def(rec.output).rarity == rarity:
			return rec
	return null


static func run_tier_off(t: TestCase) -> void:
	t.begin("MOD-11 A2 · 关绿档：绿配方标准制作拒、什么都不动；白档照做；铁匠铺补缺料路线不受分档键影响")
	var c := R._content()
	var f := R._flow(c, [])
	f.smith_recipes = SmithRecipeDef.load_all()
	f.meta.funds = 100000
	f.meta.dust = 100000
	var white := _tier_recipe(f.items, 0)
	var green := _tier_recipe(f.items, 1)
	t.check(white != null and green != null, "白、绿各找到一张（%s / %s）" % [white.id if white else "-", green.id if green else "-"])
	for rec in [white, green]:
		if rec.tech != &"":
			f.meta.tech_levels[String(rec.tech)] = rec.tech_level
		f.meta.facility_levels[Smithy.ID] = maxi(int(f.meta.facility_levels.get(Smithy.ID, 1)), maxi(rec.level, 1))
	f.save_meta()
	var host := H.new(f, {SW.tier_key(1): false})
	t.check(not bool(host.gates()["tiers"][1]["ok"]) and bool(host.gates()["tiers"][0]["ok"]), "资格：绿关白开")
	var qg := StandardCraft.quote_key(StandardCraft.plan(f.meta, green, StandardCraft.MODE_DUST, f.items))
	var before := X._snap(f)
	var bytes := _bytes(f)
	t.eq(host.standard_craft(green.id, StandardCraft.MODE_DUST, qg), H.PREFIX + SW.WHY_DEV_OFF, "绿：拒")
	t.eq([X._snap(f), _bytes(f) == bytes, f.meta.craft_ops], [before, true, 0], "绿：什么都没动")
	var qw := StandardCraft.quote_key(StandardCraft.plan(f.meta, white, StandardCraft.MODE_DUST, f.items))
	t.eq(host.standard_craft(white.id, StandardCraft.MODE_DUST, qw), "", "白：照做")
	t.eq(H.new(f).standard_craft(green.id, StandardCraft.MODE_DUST, StandardCraft.quote_key(StandardCraft.plan(f.meta, green, StandardCraft.MODE_DUST, f.items))), "", "去掉覆盖：绿照做")
	t.check(host.forge(&"no_such_recipe") != H.PREFIX + SW.WHY_DEV_OFF, "铁匠铺路线：不看分档键（交原服务给原因）")
	S.cleanup(R.SLOT)


static func run_no_service(t: TestCase) -> void:
	t.begin("MOD-11 A2 · 没有服务：一律拒 no_service")
	var host := H.new(null)
	t.eq([host.refresh_affix(1, 0, "q"), host.choose_refresh(1, true), host.fill_affix(1, "q")["why"], host.transfer_affix(1, 0, 2, 0, "q")["why"],
		host.standard_craft(&"x", "dust"), host.forge(&"x")], [H.PREFIX + "no_service", H.PREFIX + "no_service", H.PREFIX + "no_service",
		H.PREFIX + "no_service", H.PREFIX + "no_service", H.PREFIX + "no_service"], "六个入口")
