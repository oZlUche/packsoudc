extends RefCounted
## MOD-521：路线休整点与出口商店的占位。主路 1-2-3-4-5-6-7（内部 2..6 在第 2 环），宿主整段、宿主逐步与独立账三方对照。

const K := preload("res://core/run/mod_521/mod521_keys.gd")
const B := preload("res://core/run/mod_521/mod521_bench.gd")


const NAMES := {"基本": "basic", "单个内部点": "single", "比例重合": "overlap", "比例重合又禁止相邻": "adjacent", "出口商店": "exit_shop",
	"出口首格已有商店": "exit_has", "出口那一环配额满": "exit_full", "路线环商店配额满": "quota", "路线上已有未锁定商店": "reuse_free",
	"两路共享节点": "shared", "无合法空位": "blocked", "喘气型不含商店": "no_shop"}


static func _case(t: TestCase, name: String) -> Dictionary:
	var b := B.make(B.preset(NAMES[name]))
	var hs := b.host_steps()
	var o := b.own()
	t.eq(hs, o, name + "：宿主逐步（首选格、挪位、查找顺序、占位与跳过）= 独立账")
	t.eq(b.host(), hs.final, name + "：宿主整段的类型、锁定与各路线可用点 = 逐步终态")
	return hs


static func _acts(hs: Dictionary) -> Array:
	return hs.steps.map(func(s): return [s.get("type", ""), s.act, s.get("id", -1)])


static func run_keys(t: TestCase) -> void:
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: []}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(B.make(B.preset("basic"), {K.KEY: false}).own(), {}, "关：独立账不出明细")
	t.eq(B.preset("nope"), {}, "未知例：空")


static func run_basic(t: TestCase) -> void:
	var hs := _case(t, "基本")
	t.eq(hs.steps.map(func(s): return [s.k0, s.k, s.tried]), [[1, 1, [3]], [3, 3, [5]]], "5 个内部点：1/3 → 第 1 格（3），2/3 → 第 3 格（5）")
	t.eq(hs.final.routes, [{"rest": [3], "shop": [5]}], "路线可用：休息 3、商店 5")
	t.eq(hs.final.locked, [1, 3, 5, 7], "放下的都锁定")


static func run_single(t: TestCase) -> void:
	var hs := _case(t, "单个内部点")
	t.eq(_acts(hs), [["rest", "put", 2], ["shop", "none", -1]], "休息占了唯一的 2，商店没有可试的格")
	t.eq(hs.steps[1].tried, [], "商店：查找顺序为空")
	t.eq(hs.final.routes, [{"rest": [2], "shop": []}], "这条路线没有商店")


static func run_overlap(t: TestCase) -> void:
	var hs := _case(t, "比例重合")
	t.eq(hs.steps.map(func(s): return [s.k0, s.k, s.get("id", -1)]), [[2, 2, 4], [2, 3, 5]], "都在 1/2：休息 4，商店首选撞位往尽头挪一格到 5")
	hs = _case(t, "比例重合又禁止相邻")
	t.eq(hs.steps[1].tried, [5, 6], "商店：5 挨着休息 4（禁止相邻）不行，再往尽头试 6")
	t.eq(hs.final.routes, [{"rest": [4], "shop": [6]}], "最终商店 6")


static func run_exit(t: TestCase) -> void:
	var hs := _case(t, "出口商店")
	t.eq(_acts(hs), [["exit_shop", "put", 8], ["rest", "put", 3], ["shop", "exit_has_shop", -1]], "出口后第一格放商店，路线上就不放")
	t.eq(hs.final.routes, [{"rest": [3], "shop": [8]}], "可用商店 = 出口后的 8")
	hs = _case(t, "出口首格已有商店")
	t.eq(_acts(hs)[0], ["exit_shop", "same", 8], "已有：照样锁上")
	t.eq(hs.final.locked.has(8), true, "8 锁定")
	hs = _case(t, "出口那一环配额满")
	t.eq(_acts(hs), [["exit_shop", "refused", 8], ["rest", "put", 3], ["shop", "put", 5]], "出口放不下：照旧放在路线上")


static func run_quota(t: TestCase) -> void:
	var hs := _case(t, "路线环商店配额满")
	t.eq([hs.steps[0].tried, hs.steps[0].id], [[3, 4], 4], "休息：首选 3 已是锁定的商店，挪到 4")
	t.eq([hs.steps[1].tried, hs.steps[1].act, hs.steps[1].id], [[5, 6, 3], "reuse", 3], "商店：5、6 配额满放不下，4 已被休息占，回头用上已有的 3")
	t.eq(hs.final.routes, [{"rest": [4], "shop": [3]}], "最终：休息 4、商店 3")
	hs = _case(t, "路线上已有未锁定商店")
	t.eq([hs.steps[1].act, hs.steps[1].id], ["reuse", 5], "商店首选格本来就是商店：直接用")
	t.eq(hs.final.locked.has(5), false, "沿用的那一格没锁定（新放的才锁）")


static func run_shared(t: TestCase) -> void:
	var hs := _case(t, "两路共享节点")
	t.eq(_acts(hs), [["rest", "put", 3], ["shop", "put", 5], ["rest", "put", 4], ["shop", "reuse", 5]], "第二条路线休息放 4，商店直接用第一条放的 5")
	t.eq(hs.final.routes, [{"rest": [3, 4], "shop": [5]}, {"rest": [4], "shop": [5]}], "第一条路线因共享多了一个休息 4；两条共用商店 5")


static func run_blocked(t: TestCase) -> void:
	var hs := _case(t, "无合法空位")
	t.eq(hs.steps.map(func(s): return [s.act, s.tried]), [["none", [3, 4, 2, 5, 6]], ["none", [5, 6, 4, 3, 2]]], "查找顺序：首选、往尽头一格、往出生一格……全都放不下")
	t.eq(hs.final.routes, [{"rest": [], "shop": []}], "这条路线什么都没有（精英、高危、区内路线点、锁定）")


static func run_no_shop(t: TestCase) -> void:
	var hs := _case(t, "喘气型不含商店")
	t.eq(_acts(hs), [["rest", "put", 3], ["shop", "not_haven", -1]], "商店不在喘气型里：跳过，也不放出口商店")
