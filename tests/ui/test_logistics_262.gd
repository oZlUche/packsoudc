## 262（作者 14:19）：集市、铁匠铺默认就有（1 级），和出售并成「后勤」一页；科技「集市」「铁匠铺」改义为「高级货物」「高级配方」（铺子再升一级）；
## 左列三个页签（仓库 / 后勤 / 书架），后勤选中时底下滑出三颗分页小键（待定 1 选 A）；老档 v3 的两项科技级数沿用、3 压 2
extends RefCounted

const W178 := preload("res://tests/ui/test_base_warehouse_178.gd")
const T110 := preload("res://tests/meta/test_tech.gd")
const Bare := preload("res://tests/ui/test_no_bare_text_226.gd")


static func run_default_level(t: TestCase) -> void:
	t.begin("262 · 没点科技：集市、铁匠铺都是 1 级；高级货物 1 级 = 集市 2 级（6 格）；科技面板说的是铺子下一级")
	var m := T110._meta()
	t.eq(m.facility_level(Market.ID), MetaState.BASE_FACILITY_LEVEL, "集市 1 级")
	t.eq(m.facility_level(Smithy.ID), 1, "铁匠铺 1 级")
	var db := T110._db()
	var rules := Market.load_rules()
	Market.restock(m, rules, db, BagPool.standard())
	t.eq(m.market_stock.size(), 4, "没点科技就有 4 格货")
	var techs := GameFlow.load_techs()
	m.tech_levels["market"] = 1
	TechService.derive(m, techs)
	Market.restock(m, rules, db, BagPool.standard())
	t.eq(m.market_stock.size(), 6, "高级货物 1 级：6 格")
	var def := TechService.find(techs, &"market")
	t.eq(def.effect.describe_level(1), Market.describe_level(rules, 2), "科技第 1 级的效果 = 集市第 2 级")
	var smithy := TechService.find(techs, &"smithy")
	t.eq(smithy.effect.describe_level(2), Smithy.describe_level(3), "高级配方第 2 级 = 铁匠铺第 3 级")
	t.eq(def.max_level(), 2, "高级货物两级")
	t.eq(smithy.max_level(), 2, "高级配方两级")


static func run_migrate_v3(t: TestCase) -> void:
	t.begin("262 · 老档 v3 → v4：高级货物 / 高级配方的级数沿用（铺子白得一级），3 压到 2；读回来集市 3 级、铁匠铺 2 级")
	var text := FileAccess.get_file_as_string("res://tests/fixtures/meta_v3.json")
	var raw: Dictionary = JSON.parse_string(text)
	t.eq(int(raw["version"]), 3, "样本是 v3")
	t.eq(int(raw["tech_levels"]["market"]), 3, "样本里集市点到 3 级")
	var up := MetaMigrations.upgrade(raw)
	t.eq(int(up["version"]), MetaState.SAVE_VERSION, "升到当前版本")
	t.eq(int(up["tech_levels"]["market"]), 2, "3 压到 2")
	t.eq(int(up["tech_levels"]["smithy"]), 1, "1 级照旧")
	t.eq(int(raw["tech_levels"]["market"]), 3, "不改入参")
	var m := MetaSave.from_text(text, T110._db(), GameFlow.load_meta_rules(), GameFlow.load_techs())
	t.not_null(m, "v3 的档读得回来")
	if m != null:
		t.eq(Market.level(m), 3, "集市 3 级")
		t.eq(Smithy.level(m), 2, "铁匠铺 2 级")


static func frame_logistics_tab(t: TestCase, root: Window) -> void:
	t.begin("262 · 快捷导航：设施和管理两组；点设施键进那页、收起导航；集市 / 铁匠铺整页不带仓库；sell 落仓库页；中英 × 三档字号放得进屏")
	ItemInstance.reset_uid_counter()
	var f := W178._flow()
	var s: Control = W178._screen(f, root)
	var subs: Dictionary = s.sub_tab_buttons()
	t.eq(subs.keys(), ["market", "smithy", "puzzles"], "没有别的势力来：设施只有集市 / 铁匠铺 / 小题册")
	for key in ["market", "smithy"]:
		s.camp_nav().toggle(Rect2(0, 0, 100, 40))
		(subs[key] as Button).pressed.emit()
		t.check(s.page() == key and s.sub_tab() == key and (s._pages[key] as Control).visible, "点 %s：进那页" % key)
		t.check(not s.camp_nav().visible and not s._right.visible, "%s：导航收起、不露仓库" % key)
		t.eq(s.camp_bar().title(), UiText.t(key + ".title"), "顶栏写这页的名字")
	s.show_tab("sell")
	t.check(s.tab() == "warehouse" and s.shelf().is_visible_in_tree(), "268：老名字 sell → 仓库页")
	t.eq(s.sub_tab(), "", "不在设施页")
	t.check(s.escape() and s.tab() == "expedition", "Esc 回出征页（264）")
	s.camp_nav().toggle(Rect2(0, 0, 100, 40))
	t.eq(Bare.audit(s, "logistics262"), [] as Array[String], "没有裸字")
	s.queue_free()
	W178._cleanup()
	for lang in ["zh", "en"]:
		UiText.lang = lang
		for tier in [&"small", &"medium", &"large"]:
			UiTheme.with_text_size(tier, func():
				var sc: Control = W178._screen(f, root)
				for key in ["expedition", "warehouse", "smithy"]:
					sc.show_tab(key)
					sc.layout()
					var need: Vector2 = sc._margin.get_combined_minimum_size()
					t.check(need.x <= 1920.0 and need.y <= 1080.0, "%s %s：%s 页 %s 放得进 1920 × 1080" % [lang, tier, key, need])
				sc.free())
	UiText.lang = "zh"
	W178._cleanup()
