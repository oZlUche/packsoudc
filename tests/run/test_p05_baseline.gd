## P05-0 · 动手前固定现状：功能基线 266dcad74 上由 [code]tools/p05/freeze_samples.gd[/code] 走真游戏存下的 8 份样本
## （[code]tests/fixtures/saves/2026-12-14-p05-*[/code]）。这里把每份里「P05 不许弄丢的东西」逐项钉住：
## 版本、旧品质 0/1/2、P04 永久词条、旧赐福派生、铸牌附魔、玩家锁定、资金和尘、仓满、局中临时层、回购（东西在商人棋盘上）、
## 托付已交出、结算待收、结算重进；每件实物在局外 / 局内只出现一处；读回 → 写出 → 再读回 → 再写出逐字节相同。
## 之后 P05 的改动只能按任务书改变这里列出的行为（改了要在开发页给对照和理由）。
extends RefCounted

const SAVES := "res://tests/fixtures/saves/"
const STAMP := "2026-12-14-p05-"
## 冻结时的局外 / 局内存档版本（样本文件里写的）
const META_VERSION := 10
const RUN_VERSION_KEY := "version"
## 8 份样本：名字 → 有没有局内档
const SAMPLES := {"warehouse": false, "full": false, "midrun": true, "buyback": true, "entrust": true,
	"settle_due": false, "settle_full": false, "reentry": false}


static func _content() -> TestSupport.Content:
	return TestSupport.load_content("free_mode", ["faiths"])


static func _text(name: String, file: String) -> String:
	return FileAccess.get_file_as_string(SAVES + STAMP + name + "/" + file)


static func _meta(c: TestSupport.Content, name: String, report: SaveReport = null) -> MetaState:
	return MetaSave.from_text(_text(name, "meta.json"), c.items, c.meta_rules, [], report)


static func _run(c: TestSupport.Content, name: String, report: SaveReport = null) -> RunState:
	return RunSave.from_text(_text(name, "run.json"), c.items, c.enemies, null, report)


## 局外所有放东西的地方（仓库、结算棋盘、包架）
static func _meta_items(m: MetaState) -> Array:
	var out: Array = m.warehouse.items().duplicate()
	if m.board != null:
		out.append_array(m.board.items())
	if m.rack != null:
		out.append_array(m.rack.items())
	return out


static func _find(list: Array, id: StringName) -> Array:
	return list.filter(func(i: ItemInstance) -> bool: return i.def != null and i.def.id == id)


static func run_files_and_versions(t: TestCase) -> void:
	t.begin("P05-0 · 8 份样本都在、版本是冻结时的、读回来不丢不折钱")
	var c := _content()
	for name in SAMPLES:
		var raw = JSON.parse_string(_text(name, "meta.json"))
		t.check(raw is Dictionary, "%s/meta.json 是 JSON 对象" % name)
		if not (raw is Dictionary):
			continue
		t.eq(int((raw as Dictionary).get("version", -1)), META_VERSION, "%s 局外档版本" % name)
		var rep := SaveReport.new()
		var m := _meta(c, name, rep)
		t.not_null(m, "%s 局外档读得回来" % name)
		t.check(rep.dropped.is_empty(), "%s 局外档没有丢掉的（%s）" % [name, rep.dropped])
		t.eq(FileAccess.file_exists(SAVES + STAMP + name + "/run.json"), bool(SAMPLES[name]), "%s 有没有局内档" % name)
		if bool(SAMPLES[name]):
			var rr := SaveReport.new()
			var run := _run(c, name, rr)
			t.not_null(run, "%s 局内档读得回来" % name)
			t.check(rr.dropped.is_empty(), "%s 局内档没有丢掉的（%s）" % [name, rr.dropped])
			if run != null:
				run.dispose()


static func run_roundtrip_stable(t: TestCase) -> void:
	t.begin("P05-0 · 读回 → 写出 → 再读回 → 再写出：两次写出逐字节相同（局外、局内各自）")
	var c := _content()
	for name in SAMPLES:
		var m := _meta(c, name)
		if m == null:
			t.check(false, "%s 读不回来" % name)
			continue
		var once := MetaSave.to_text(m)
		var m2 := MetaSave.from_text(once, c.items, c.meta_rules, [])
		t.not_null(m2, "%s 写出的局外档读得回来" % name)
		if m2 != null:
			t.eq(MetaSave.to_text(m2), once, "%s 局外档第二次写出和第一次相同" % name)
		if bool(SAMPLES[name]):
			var run := _run(c, name)
			if run == null:
				t.check(false, "%s 局内档读不回来" % name)
				continue
			var r1 := RunSave.to_text(run)
			var run2 := RunSave.from_text(r1, c.items, c.enemies, null)
			t.not_null(run2, "%s 写出的局内档读得回来" % name)
			if run2 != null:
				t.eq(RunSave.to_text(run2), r1, "%s 局内档第二次写出和第一次相同" % name)
				run2.dispose()
			run.dispose()


static func run_warehouse_rights(t: TestCase) -> void:
	t.begin("P05-0 · 仓库样本：旧品质 0/1/2、永久词条、旧赐福、附魔、锁定、资金和尘都在")
	var c := _content()
	var m := _meta(c, "warehouse")
	t.not_null(m, "读回")
	if m == null:
		return
	var all := m.warehouse.items()
	var cleaver := _find(all, &"cleaver")
	var longsword := _find(all, &"longsword")
	t.eq(cleaver.size(), 1, "一把劈刀")
	t.eq(longsword.size(), 1, "一把长剑")
	if cleaver.size() == 1:
		t.eq((cleaver[0] as ItemInstance).quality(), 1, "劈刀旧品质 1")
	if longsword.size() == 1:
		t.eq((longsword[0] as ItemInstance).quality(), 2, "长剑旧品质 2")
	var q0 := _find(all, &"shortsword").filter(func(i: ItemInstance) -> bool: return not i.state.has(ItemInstance.QUALITY_KEY))
	t.check(q0.size() >= 1, "品质 0 的短剑不写品质键")
	for id in [&"round_shield", &"leather_armor", &"scimitar", &"chain_mail"]:
		var got := _find(all, id)
		t.eq(got.size(), 1, "%s 一件" % id)
		if got.size() != 1:
			continue
		var a := ItemAffixes.of(got[0])
		t.check(not a.is_empty(), "%s 带 P04 永久词条" % id)
		t.eq(ItemAffixes.problems((got[0] as ItemInstance).def, a, c.items), [] as Array[String], "%s 词条合法" % id)
	var blessed := _find(all, &"kite_shield_earth")
	t.eq(blessed.size(), 1, "旧赐福派生的鸢盾（定义 kite_shield_earth）")
	if blessed.size() == 1:
		t.eq((blessed[0] as ItemInstance).def.blessed_of, &"kite_shield", "派生记着本体")
	var axe := _find(all, &"battle_axe")
	t.eq(axe.size(), 1, "附魔的战斧")
	if axe.size() == 1:
		var ench := Forge.enchant_of(axe[0])
		t.check(not ench.is_empty(), "战斧有铸牌附魔")
		t.eq(Forge.problem(ench), "", "附魔查得到表行")
	var mail := _find(all, &"chain_mail")
	var knife := _find(all, &"knife").filter(func(i: ItemInstance) -> bool: return i.is_locked_by_player())
	t.check(mail.size() == 1 and (mail[0] as ItemInstance).is_locked_by_player(), "带词条的锁子甲锁着")
	t.eq(knife.size(), 1, "一把锁着的小刀")
	t.check(m.funds >= 731, "资金（%d）" % m.funds)
	t.eq(m.dust, 40, "尘")


static func run_full_warehouse(t: TestCase) -> void:
	t.begin("P05-0 · 仓满样本：连 1 格的燧石都放不下；同一批旧权益照旧在")
	var c := _content()
	for name in ["full", "settle_full", "reentry"]:
		var m := _meta(c, name)
		t.not_null(m, "%s 读回" % name)
		if m != null:
			t.check(not m.warehouse.can_admit(c.items.get_def(&"flint")), "%s 仓库满" % name)
			t.eq(_find(m.warehouse.items(), &"longsword").size(), 1, "%s 品质长剑还在" % name)


static func run_midrun(t: TestCase) -> void:
	t.begin("P05-0 · 局中样本：搜到的钢圆盾带永久词条、挂着大地守护；每件只在一处")
	var c := _content()
	var run := _run(c, "midrun")
	t.not_null(run, "读回")
	if run == null:
		return
	var mine: Array = run.board.items() + run.storage.items()
	var shields := _find(mine, &"steel_round_shield").filter(func(i: ItemInstance) -> bool: return not ItemAffixes.of(i).is_empty())
	t.eq(shields.size(), 1, "一面带词条的钢圆盾")
	if shields.size() == 1:
		t.check(TempLayers.held(shields[0]), "挂着大地守护（临时层）")
		t.check(run.board.has_item((shields[0] as ItemInstance).uid), "在包里")
	var uids := {}
	for raw in mine:
		uids[(raw as ItemInstance).uid] = int(uids.get((raw as ItemInstance).uid, 0)) + 1
	t.check(uids.values().all(func(n: int) -> bool: return n == 1), "局内编号不重复")
	run.dispose()


## 局内档里商人棋盘上的东西（原始 JSON：node.content.shop.board）
static func _shop_items(name: String) -> Array:
	var out: Array = []
	var d = JSON.parse_string(_text(name, "run.json"))
	var stack: Array = [d]
	while not stack.is_empty():
		var o = stack.pop_back()
		if o is Dictionary:
			var od := o as Dictionary
			if od.has("shop") and od["shop"] is Dictionary and (od["shop"] as Dictionary).has("board"):
				var b2: Array = []
				var inner: Array = [(od["shop"] as Dictionary)["board"]]
				while not inner.is_empty():
					var x = inner.pop_back()
					if x is Dictionary and (x as Dictionary).has("def") and (x as Dictionary).has("uid"):
						b2.append(x)
					elif x is Dictionary:
						inner.append_array((x as Dictionary).values())
					elif x is Array:
						inner.append_array(x)
				out.append_array(b2)
			stack.append_array(od.values())
		elif o is Array:
			stack.append_array(o)
	return out


static func run_buyback(t: TestCase) -> void:
	t.begin("P05-0 · 回购样本：卖掉的品质劈刀摆在商人棋盘上（可回购），自己这边没有同一件")
	var c := _content()
	var on_shop := _shop_items("buyback").filter(func(d: Dictionary) -> bool:
		return String(d["def"]) == "cleaver" and int((d.get("state", {}) as Dictionary).get(ItemInstance.QUALITY_KEY, 0)) == 1)
	t.eq(on_shop.size(), 1, "商人棋盘上一把品质 1 的劈刀")
	var run := _run(c, "buyback")
	t.not_null(run, "读回")
	if run == null:
		return
	if on_shop.size() == 1:
		var uid := int(on_shop[0]["uid"])
		t.check(not run.board.has_item(uid) and not run.storage.has_item(uid), "自己的包和地上都没有这一件（编号 %d）" % uid)
	var mine := (run.board.items() + run.storage.items()).filter(func(i: ItemInstance) -> bool: return i.def.id == &"cleaver" and i.quality() == 1)
	t.eq(mine.size(), 0, "自己这边没有品质 1 的劈刀")
	run.dispose()


static func run_entrust(t: TestCase) -> void:
	t.begin("P05-0 · 托付样本：带词条的钢圆盾在托付格子里、已交出，不在包里")
	var c := _content()
	var run := _run(c, "entrust")
	t.not_null(run, "读回")
	if run == null:
		return
	var safe := SafeModule.of(run)
	t.check(safe != null and safe.inventory != null, "这一局有托付")
	if safe == null or safe.inventory == null:
		run.dispose()
		return
	var held := _find(safe.inventory.items(), &"steel_round_shield").filter(func(i: ItemInstance) -> bool: return not ItemAffixes.of(i).is_empty())
	t.eq(held.size(), 1, "托付格子里一面带词条的钢圆盾")
	if held.size() == 1:
		var uid := (held[0] as ItemInstance).uid
		t.check(safe.is_sealed(uid), "已交出")
		t.check(not run.board.has_item(uid) and not run.storage.has_item(uid), "包里、地上都没有")
		t.check(not TempLayers.held(held[0]), "交出后不挂临时层")
	run.dispose()


static func run_settle(t: TestCase) -> void:
	t.begin("P05-0 · 结算样本：带词条的钢圆盾在局外只出现一处（待收在结算棋盘上），重进后不变")
	var c := _content()
	for name in ["settle_due", "settle_full", "reentry"]:
		var m := _meta(c, name)
		t.not_null(m, "%s 读回" % name)
		if m == null:
			continue
		var all := _meta_items(m)
		var shields := _find(all, &"steel_round_shield").filter(func(i: ItemInstance) -> bool: return not ItemAffixes.of(i).is_empty())
		t.eq(shields.size(), 1, "%s 带词条的钢圆盾一件" % name)
		if shields.size() == 1:
			t.check(m.board != null and m.board.has_item((shields[0] as ItemInstance).uid), "%s 在结算棋盘上待收" % name)
			t.check(not TempLayers.held(shields[0]), "%s 回营不挂临时层" % name)
		var uids := {}
		for raw in all:
			uids[(raw as ItemInstance).uid] = int(uids.get((raw as ItemInstance).uid, 0)) + 1
		t.check(uids.values().all(func(n: int) -> bool: return n == 1), "%s 局外编号不重复" % name)
	var a := _meta(c, "settle_full")
	var b := _meta(c, "reentry")
	if a != null and b != null:
		t.eq(_meta_items(b).size(), _meta_items(a).size(), "重进前后局外件数相同")
		t.eq(b.funds, a.funds, "重进前后资金相同")
		t.eq(b.dust, a.dust, "重进前后尘相同")
