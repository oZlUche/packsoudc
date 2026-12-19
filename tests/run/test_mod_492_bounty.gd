## MOD-492：节点额外奖励的有效档位与材料例外；独立列有效池并同种子重放抽取，与原 bounty_candidates / bounty_pick 对照
extends RefCounted

const X := preload("res://core/run/mod_492/mod492_bounty.gd")


static func run_config(t: TestCase) -> void:
	t.begin("开关：缺省开；关 / 非布尔只停明细；未知键留；存读回")
	t.check(X.look(Mod492Config.from({})).has("rows"), "缺省开")
	t.eq(String(X.look(Mod492Config.from({"loot.bounty_pool_detail": false})).get("stopped", "")), "off", "关")
	t.eq(String(X.look(Mod492Config.from({"loot.bounty_pool_detail": 2})).get("stopped", "")), "invalid", "非布尔")
	var c := Mod492Config.from({"loot.bounty_pool_detail": false, "zz": 1})
	t.eq(c.unknown, {"zz": 1}, "未知键留")
	t.eq(Mod492Run.restore(JSON.parse_string(JSON.stringify(Mod492Run.save(c)))).why(), "off", "存读回")


static func _live(r: Dictionary) -> Array:
	return (r["mine"]["live"] as Array).map(func(l: Dictionary) -> Array: return [int(l["rarity"]), l["pool"]])


static func run_rows(t: TestCase) -> void:
	t.begin("各情形：档位、权重、候选次序、每次抽取与下一随机值都与独立计算一致")
	var by := {}
	for r: Dictionary in X.look()["rows"]:
		t.eq(r["bad"], [], String(r["name"]))
		by[r["name"]] = r
	t.eq(by["未配置"]["got"]["picks"], ["", "", "", "", "", ""], "这类点没配：全空，不算错")
	t.eq(by["配齐却无合法件"]["mine"]["state"], "空池", "配了 1 档但只有包、金银和非白名单素材：空池（原入口报错，套件里不跑）")
	t.eq(_live(by["仅一档"]), [[3, ["w3"]]], "仅一档：素材 ore3 不在白名单，只剩 w3")
	t.eq(_live(by["混合空档"]), [[2, ["a2", "gear2", "w2"]], [5, ["r5"]]], "1 档无合法件、3 档权重 0 都跳过")
	t.eq(_live(by["普通件与素材零件同档"]), [[2, ["a2", "gear2", "w2"]]], "同档：零件 gear2 在白名单留下，素材 ore2、包、金银去掉")
	t.eq(_live(by["白名单命中"]), [[2, ["a2", "gear2", "ore2", "w2"]], [3, ["ore3", "w3"]]], "白名单放进素材；包即使在白名单也去掉")
	t.eq(_live(by["负权重"]), [[3, ["w3"]]], "负权重档跳过")
	t.eq(by["调换库插入序"]["got"]["picks"], by["混合空档"]["got"]["picks"], "调换库插入序：候选次序与每次结果不变")
	t.eq(by["调换库插入序"]["got"]["next"], by["混合空档"]["got"]["next"], "随机消耗也不变")
	var dup: Dictionary = by["档位键重复"]
	t.eq(dup["got"]["rarities"], [3, 3], "键「3」和「03」：原入口列两遍 3 档")
	t.eq(dup["got"]["weights"], [1.0, 1.0], "两遍都按「3」查权重，「03」写的 5 被忽略")
	t.check(not (dup["notes"] as Array).is_empty(), "与按键各取权重的独立计算不同，记为观察")


static func run_repeat(t: TestCase) -> void:
	t.begin("两轮重放一致")
	t.eq(str(X.look()), str(X.look()), "两轮逐字一致")
