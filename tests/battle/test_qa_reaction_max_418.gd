## QA-Entrust-Coverage#qa418-394（MOD-418 P2）：反应缩放的 max 不是数时导入报错（指到效果和字段），不再 float() 成 0 静默解除上限；
## 合法写法照旧：数值上限封顶、≤ 0 不封顶、可省略、按秒必填、per_stack 四舍五入、n/2 向下取整且 0 跳过
extends RefCounted

const AuthoringContext := preload("res://core/authoring/authoring_context.gd")


static func _data(amount: Dictionary) -> Dictionary:
	return {"id": "fire_poison", "display_name": "爆燃", "elements": ["fire", "poison"], "effects": [
		{"type": "deal_damage", "damage_type": "fire", "amount": amount, "damage_stat": ""},
		{"type": "apply_status", "buff": "scorch", "stacks": {"stacks": "n/2"}},
	]}


static func _import(data: Dictionary, report: ImportReport) -> ReactionDef:
	return ContentImporter.import_reaction(data, AuthoringContext.context(), report)


static func _dmg(def: ReactionDef, n: int) -> float:
	var effs := def.effects_for(n)
	return (effs[0] as DealDamage).amount if not effs.is_empty() and effs[0] is DealDamage else -1.0


static func run_bad_max(t: TestCase) -> void:
	t.begin("qa-418 · max 不是数：导入报错，指到 effects[0].amount.max，不产出资源")
	for bad in ["abc", "2", true, null, [2], {"v": 2}]:
		var r := ImportReport.new()
		var def := _import(_data({"per_stack": 3.0, "max": bad}), r)
		t.check(not r.ok(), "max = %s：报错" % JSON.stringify(bad))
		t.check(r.to_text().contains("effects[0].amount.max"), "max = %s：指到效果和字段（%s）" % [JSON.stringify(bad), r.to_text().strip_edges()])
		t.check(def == null or not r.ok(), "max = %s：报告不通过 → 批量导入整批不写（import_content 全有或全无）" % JSON.stringify(bad))
		if def != null:
			t.eq(def.scaling.size(), 1, "max = %s：写错的那行不记进缩放表（不留一条无上限的行）" % JSON.stringify(bad))
	var r2 := ImportReport.new()
	_import(_data({"stacks": "n", "max": "abc"}), r2)
	t.check(not r2.ok() and r2.to_text().contains("effects[0].amount.max"), "stacks: n 的 max 写错同样拦下")
	var r3 := ImportReport.new()
	ContentImporter.import_reaction({"id": "fire_poison", "display_name": "x", "elements": ["fire", "poison"], "effects": [
		{"type": "apply_status", "buff": "deflect", "duration_sec": {"seconds": "n", "max": "abc"}}]}, AuthoringContext.context(), r3)
	t.check(not r3.ok() and r3.to_text().contains("effects[0].duration_sec.max"), "按秒的 max 写错也拦下（%s）" % r3.to_text().strip_edges())


static func run_legal(t: TestCase) -> void:
	t.begin("qa-418 · 合法写法照旧：上限 2 封顶、0 / 负数 / 省略不封顶，导出重读不变；按秒缺 max 仍报错；n/2 与 per_stack 取整不变")
	var cases := [[2, 2.0], [2.0, 2.0], [0, 9.0], [-1, 9.0], [null, 9.0]]
	for c in cases:
		var spec := {"per_stack": 3.0}
		if c[0] != null:
			spec["max"] = c[0]
		var r := ImportReport.new()
		var def := _import(_data(spec), r)
		var tag := "省略" if c[0] == null else str(c[0])
		t.check(r.ok() and def != null, "max %s：导得进（%s）" % [tag, r.to_text().strip_edges()])
		if def == null:
			continue
		t.eq(_dmg(def, 3), c[1], "max %s：N = 3 伤害 %s" % [tag, c[1]])
		var dumped := ContentExporter.dump(def)
		t.eq((dumped["effects"][0]["amount"] as Dictionary).has("max"), c[0] != null, "max %s：导出时有无 max 照原样" % tag)
		var again := ImportReport.new()
		var back := ContentImporter.import_reaction(JSON.parse_string(ContentExporter.to_json(dumped)), AuthoringContext.context(), again)
		t.check(again.ok() and back != null and _dmg(back, 3) == c[1], "max %s：导出重读 N = 3 仍是 %s" % [tag, c[1]])
	var r4 := ImportReport.new()
	ContentImporter.import_reaction({"id": "fire_poison", "display_name": "x", "elements": ["fire", "poison"], "effects": [
		{"type": "apply_status", "buff": "deflect", "duration_sec": {"seconds": "n"}}]}, AuthoringContext.context(), r4)
	t.check(not r4.ok() and r4.to_text().contains("max"), "按秒缺 max 仍报错")
	var r5 := ImportReport.new()
	var def5 := _import(_data({"per_stack": 0.5}), r5)
	t.check(r5.ok(), "per_stack 0.5 导得进")
	if def5 != null:
		var half3 := def5.effects_for(3)
		t.eq((half3[1] as ApplyStatus).stacks, 1, "N = 3：n/2 = 1（向下取整）")
		t.eq(def5.effects_for(1)[1], null, "N = 1：n/2 = 0，这条跳过（置空不跑）")
	var r6 := ImportReport.new()
	var def6 := _import({"id": "fire_poison", "display_name": "x", "elements": ["fire", "poison"], "effects": [
		{"type": "apply_status", "buff": "scorch", "stacks": {"per_stack": 0.5}}]}, r6)
	if def6 != null:
		t.eq((def6.effects_for(3)[0] as ApplyStatus).stacks, 2, "整数层数 per_stack 0.5 × 3 = 1.5 → 四舍五入 2")
