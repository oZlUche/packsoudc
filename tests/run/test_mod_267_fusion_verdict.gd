## MOD-267：赐福材料合成的择神与成品回退（真配方、真道具库、真神表；预览与确认同一份判定）。
extends RefCounted

const Q := preload("res://core/run/mod_267/mod267_fusion_verdict.gd")
const B := preload("res://tests/run/test_blessed_fusion_312.gd")


static func faiths(s: RunState) -> Array:
	return s.faith_defs.keys()


static func ex(s: RunState, a: StringName, b: StringName, active: StringName = &"") -> Dictionary:
	return Q.explain(CraftingModule.of(s).recipes, s.items.get_def(a), s.items.get_def(b), s.items, faiths(s), active)


## 原解析（对照）
static func orig(s: RunState, a: StringName, b: StringName, active: StringName = &"") -> Dictionary:
	return B._res(s, a, b, active)


static func brief(v: Dictionary) -> Array:
	return [v["code"], v["output_id"], v["kept_faith"], v["dropped_faith"], v["pick_by"], v["warnings"]]


static func run_levels(t: TestCase) -> void:
	t.begin("MOD-267 · 普通、同神、一件赐福、异神非双武器按当前信仰 / 定价 / 神 id 逐级择神；交换左右结论一样；结果 = 原解析")
	var s := B._run()
	var cases := [
		["普通 + 普通", &"knife", &"knife", &"", [Q.READY, &"twin_blades", &"", &"", Q.BY_NONE, []]],
		["一件蛮神", &"knife_brute", &"knife", &"", [Q.READY, &"twin_blades_brute", &"brute", &"", Q.BY_SINGLE, []]],
		["两件同神", &"knife_brute", &"knife_brute", &"", [Q.READY, &"twin_blades_brute", &"brute", &"", Q.BY_SINGLE, []]],
		["异神、信蛮神", &"beast_fang_nature", &"cleaver_brute", &"brute",
			[Q.READY, &"bloodletter_brute", &"brute", &"nature", Q.BY_ACTIVE, [FusionResolve.FAITH_DROPPED]]],
	]
	for c in cases:
		var v := ex(s, c[1], c[2], c[3])
		var w := ex(s, c[2], c[1], c[3])
		t.eq(brief(v), c[4], "%s：%s" % [c[0], v["code"]])
		t.eq(brief(w), brief(v), "%s：交换左右一样" % c[0])
		t.eq(w["sig"], v["sig"], "%s：指纹不分左右" % c[0])
		var o := orig(s, c[1], c[2], c[3])
		t.eq([v["output_id"], v["kept_faith"], v["dropped_faith"]], [o["output_id"], o["selected_faith"], o["dropped_faith"]], "%s：= 原解析" % c[0])
	var cleaver := s.items.get_def(&"cleaver_brute")
	var fang := s.items.get_def(&"beast_fang_nature")
	var by_value: StringName = &"brute" if ItemValue.of(cleaver) > ItemValue.of(fang) else &"nature"
	for active in [&"", &"earth"]:
		var v := ex(s, &"cleaver_brute", &"beast_fang_nature", active)
		t.eq([v["pick_by"], v["kept_faith"]], [Q.BY_PRICE, by_value], "当前信仰「%s」不在两位之中：按定价（%d 对 %d）" % [active, ItemValue.of(cleaver), ItemValue.of(fang)])
		t.eq(v["kept_faith"], orig(s, &"cleaver_brute", &"beast_fang_nature", active)["selected_faith"], "= 原解析")
	var v2 := ex(s, &"cleaver_brute", &"beast_fang_nature", &"nature")
	t.eq(brief(v2), [Q.READY, &"bloodletter", &"nature", &"brute", Q.BY_ACTIVE, [FusionResolve.FAITH_DROPPED, FusionResolve.BLESSING_LOST]], "信自然神：放血刀没有自然版")
	t.eq([v2["fallback_normal"], v2["base_output_id"]], [true, &"bloodletter"], "回落普通成品，并标出来")
	t.eq([v2["a"]["faith"], v2["b"]["faith"], v2["a"]["weapon"]], [&"brute", &"nature", true], "两件各自的来源神")


static func run_price_tie(t: TestCase) -> void:
	t.begin("MOD-267 · 定价相等时按神 id：构造两件同价的异神非双武器（复制真道具改定价，只放进这次的库副本）")
	var s := B._run()
	var db := s.items
	var cleaver := db.get_def(&"cleaver_brute")
	var fang := db.get_def(&"beast_fang_nature")
	var v := Q.explain(CraftingModule.of(s).recipes, cleaver, fang, db, faiths(s), &"")
	var fang2 := fang.duplicate() as ItemDef
	fang2.value = cleaver.value
	var same_price := ItemValue.of(fang2) == ItemValue.of(cleaver)
	t.check(same_price or v["pick_by"] == Q.BY_PRICE, "同价构造成立（或原本就按定价）")
	if same_price:
		var w := Q.explain(CraftingModule.of(s).recipes, cleaver, fang2, db, faiths(s), &"")
		t.eq([w["pick_by"], w["kept_faith"]], [Q.BY_ID, &"brute"], "同价：按神 id 文本取 brute")
		t.eq(w["kept_faith"], FusionResolve.resolve(CraftingModule.of(s).recipes, cleaver, fang2, db, faiths(s), &"")["selected_faith"], "= 原解析")


static func run_codes(t: TestCase) -> void:
	t.begin("MOD-267 · 缺成品、未知来源、无配方、禁合、没道具互不混同；全程不现造模板、不记知识")
	var s := B._run()
	var count := s.items.size()
	var recipes_n := s.lore.recipes.size()
	var met := s.lore.to_dict()
	var forb := ex(s, &"knife_brute", &"knife_sun", &"brute")
	t.eq([forb["code"], forb["ok"], forb["output_id"], forb["kind"]], [Q.FORBIDDEN, false, &"", FusionResolve.FORBIDDEN], "两把异神匕首：禁合（信其中一位也不放行）")
	t.eq(ex(s, &"knife_sun", &"knife_brute", &"sun")["code"], Q.FORBIDDEN, "换边换信仰也禁")
	t.eq(ex(s, &"knife", &"smoked_fish")["code"], Q.NO_RECIPE, "没配方")
	t.eq(Q.explain(CraftingModule.of(s).recipes, null, s.items.get_def(&"knife"), s.items, faiths(s))["code"], Q.NO_ITEM, "缺一件：没道具（原解析也是空，分不出）")
	t.check(orig(s, &"knife", &"smoked_fish").is_empty(), "原解析：没配方也是空")
	var unk := Q.explain(CraftingModule.of(s).recipes, s.items.get_def(&"knife_brute"), s.items.get_def(&"knife"), s.items, [])
	t.eq([unk["code"], unk["a"]["faith"]], [Q.FAITH_UNKNOWN, &"?"], "神表查不到来源神：未知来源")
	var r := (CraftingModule.of(s).recipes as Array).filter(func(x): return (x as RecipeDef).id == &"fuse_twin_blades")
	var bogus := (r[0] as RecipeDef).duplicate() as RecipeDef
	bogus.output = &"no_such_output"
	var miss := Q.explain([bogus], s.items.get_def(&"knife"), s.items.get_def(&"knife"), s.items, faiths(s))
	t.eq([miss["code"], miss["recipe_id"]], [Q.OUTPUT_MISSING, &"fuse_twin_blades"], "成品不在库里：缺成品")
	t.eq(s.items.size(), count, "道具库条数不变（不现造模板）")
	t.eq(s.lore.recipes.size(), recipes_n, "不记配方")
	if not met.is_empty():
		t.eq(s.lore.to_dict(), met, "不记认识")


static func run_recheck(t: TestCase) -> void:
	t.begin("MOD-267 · 预览后变更信仰：确认时重算，成品 / 留哪位 / 指纹变了就报「变了」；不变则一样")
	var s := B._run()
	var a := B._put(s, &"cleaver_brute", Vector2i(0, 0))
	var b := B._put(s, &"beast_fang_nature", Vector2i(2, 0))
	t.check(a != null and b != null, "两件在棋盘上")
	s.selected_faith = &"brute"
	var brute_ok := s.active_faith_id() == &"brute"
	var shown := Q.for_run(s, a.def, b.def)
	var again := Q.check(shown, Q.for_run(s, a.def, b.def))
	t.check(bool(again["same"]), "没变：确认时一样")
	s.selected_faith = &"nature"
	var now := Q.for_run(s, a.def, b.def)
	var c := Q.check(shown, now)
	t.check(brute_ok and s.active_faith_id() == &"nature", "两件赐福在棋盘上：信仰接得上（蛮神 → 自然神）")
	if brute_ok and s.active_faith_id() == &"nature":
		t.eq([shown["output_id"], now["output_id"]], [&"bloodletter_brute", &"bloodletter"], "信蛮神 → 信自然神：成品变了")
		t.check(not bool(c["same"]) and (c["changed"] as Array).has("kept_faith") and (c["changed"] as Array).has("sig"), "确认报变了（留哪位、指纹）")
	else:
		t.check(not bool(c["same"]) or shown["active_faith"] == now["active_faith"], "信仰没接上时：指纹随当前信仰")
	var plain := Q.explain(CraftingModule.of(s).recipes, a.def, b.def, s.items, faiths(s), &"brute")
	var plain2 := Q.explain(CraftingModule.of(s).recipes, a.def, b.def, s.items, faiths(s), &"nature")
	t.eq(Q.check(plain, plain2)["changed"], ["sig", "output_id", "kept_faith", "dropped_faith", "warnings"], "直接给信仰：这几项变")
	t.check(s.board.has_item(a.uid) and s.board.has_item(b.uid), "判定不动棋盘")
	CraftingModule.of(s).paused = true
	t.eq(Q.for_run(s, a.def, b.def)["code"], Q.MODULE_PAUSED if s.module_paused(CraftingModule.ID) else Q.READY, "合成模块停着：报停着")
	CraftingModule.of(s).paused = false
