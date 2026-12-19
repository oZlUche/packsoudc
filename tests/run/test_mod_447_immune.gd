## MOD-447：指定状态免疫与施加效果的阻断时点；同配置只换免疫名单，原链路与原实战照跑，按原追踪与事件对照
extends RefCounted

const X := preload("res://core/run/mod_447/mod447_immune.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod447Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod447Config.from({"combat.immune_status_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod447Config.from({"combat.immune_status_detail": "yes"})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod447Config.from({"combat.immune_status_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod447Run.restore(JSON.parse_string(JSON.stringify(Mod447Run.save(c)))).why(), "off", "存读回")


static func run_rows(t: TestCase) -> void:
	t.begin("同配置只换名单：链路、终层、拦下次数、反应、可见事件、关联效果逐项与推算一致")
	var res := X.run_all()
	var by := {}
	for r: Dictionary in res["rows"]:
		t.check(bool(r["ok"]), "%s：checks %s" % [r["name"], r.get("checks", {})])
		t.check(bool(r["chain"]["ok"]), "%s：定义 → 编译 → 编码 → 实战名单一致（%s）" % [r["name"], r["chain"]])
		by[r["name"]] = r
	t.check(bool(res["twin_same_name"]), "mark 与 mark_twin 同显示名、不同 id")
	var twin: Dictionary = by["免 mark_twin（同名异 ID）"]
	t.eq([twin["got"]["final"]["mod447_mark"], twin["got"]["final"]["mod447_mark_twin"]], [3, 0], "同名异 ID：只拦名单上的那个 id")
	var mark: Dictionary = by["免 mark"]
	t.eq(mark["blocked"]["mod447_mark"], 2, "同 ID 不同来源（主人与自己）：两次都拦")
	t.eq(mark["got"]["own"]["mod447_mark"], 2, "双侧目标：不在名单上的一侧照上 2 层")
	var solo: Dictionary = by["免 solo（满层刷新那一下也拦）"]
	t.eq(solo["blocked"]["mod447_solo"], 2, "免疫在先：第二次不是刷新，也记 immune")
	var none: Dictionary = by["无名单"]
	t.check(none["got"]["stacked"].has(["mod447_solo", 0, "refresh"]), "不免疫：第二次只刷新（delta 0）")
	t.eq(none["got"]["reactions"], [["ice", "fire", 2]], "冰 3 火 2：反应 2 层")
	t.eq([none["got"]["final"]["mod447_ice"], none["got"]["final"]["mod447_fire"]], [1, 0], "反应后冰余 1、火不上")
	var fire: Dictionary = by["免 fire（已有冰印）"]
	t.eq(fire["got"]["reactions"], [], "免火：在反应之前就拦，不引发反应")
	t.eq(fire["got"]["final"]["mod447_ice"], 3, "免火：冰印不减")
	var ice: Dictionary = by["免 ice（火来时没有冰印）"]
	t.eq(ice["got"]["final"]["mod447_fire"], 2, "免冰：火来时没有冰，火照上 2 层")
	var hook: Dictionary = by["免 hook（on_apply 不跑）"]
	t.eq([hook["got"]["final"]["mod447_hook"], hook["got"]["final"]["mod447_tag"], hook["blocked"]["mod447_tag"]], [0, 0, 0], "免 hook：on_apply 不跑，tag 连拦的记录也没有")
	var tag: Dictionary = by["免 tag（hook 照上，关联效果被拦）"]
	t.eq([tag["got"]["final"]["mod447_hook"], tag["got"]["final"]["mod447_tag"], tag["blocked"]["mod447_tag"]], [1, 0, 1], "免 tag：hook 照上，关联的 tag 被拦一次")
	var all: Dictionary = by["全免"]
	t.eq(all["got"]["stacked"], [], "全免：没有任何可见叠层事件")
	t.eq(all["got"]["applied"], [], "全免：没有任何 status_applied")


static func run_body(t: TestCase) -> void:
	t.begin("元素之躯不是名单免疫：is_immune 为假，另一条路挡同元素，追踪同样写 immune")
	var res := X.run_all()
	var body: Dictionary = res["rows"][res["rows"].size() - 1]
	t.eq(body["immune"], [], "火之躯这一行名单为空")
	t.check(not bool(body["got"]["is_immune"]["mod447_fire"]), "is_immune(fire) 假")
	t.check(bool(body["got"]["aura_fire"]), "has_element_aura(fire) 真")
	t.eq(body["blocked"]["mod447_fire"], 1, "fire 追踪仍写 immune —— 只看追踪分不出两条路，要配合名单")
	t.eq(body["got"]["reactions"], [["fire", "ice", 3]], "冰来时与火之躯反应，3 层全扣")
	t.eq(body["got"]["final"]["mod447_ice"], 0, "冰不留")
