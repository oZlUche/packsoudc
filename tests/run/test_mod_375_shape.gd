extends RefCounted
## MOD-375：异形物品的形状读回与落地朝向。条形、凹形、非连通、留白边框、对称、重心等距的异宽形状；
## 四种初始方向导出再读回，核规范格集、重心、朝向与重复计算稳定；无效空形状单列。只读形状定义。

const K := preload("res://core/run/mod_375/mod375_keys.gd")
const S := preload("res://core/run/mod_375/mod375_shape.gd")


static func _all_same(t: TestCase, r: Dictionary, tag: String) -> void:
	t.check(r["same_rot"] and r["same_com"] and r["same_rest"] and r["stable"] and r["roundtrip"], "%s：四向格集、重心、落地朝向与原实现同，重复计算稳定，导出读回一致（%s）" % [tag, str([r["same_rot"], r["same_com"], r["same_rest"], r["stable"], r["roundtrip"]])])


static func _rots(r: Dictionary) -> Array:
	return (r["rests"] as Array).map(func(x: Dictionary) -> int: return int(x["orig"]))


static func run_keys(t: TestCase) -> void:
	t.begin("MOD-375 · 明细开关：缺省开、布尔照用、非布尔只停这一项")
	t.eq(K.resolve({}), {"on": true, "why": "default"}, "缺键 = 开")
	t.eq(K.resolve({K.KEY: false}), {"on": false, "why": "set"}, "布尔关")
	t.eq(K.resolve({K.KEY: "on"}), {"on": false, "why": "bad_value"}, "非布尔：只停这一项")
	t.eq(S.check(ItemShape.from_bits("1"), {K.KEY: false}), {"on": false, "why": "set"}, "关了只给开关结果")


static func run_shapes(t: TestCase) -> void:
	t.begin("MOD-375 · 条形、凹形、非连通、留白边框、对称、等距异宽：独立计算与原实现逐项对照")
	var bar := S.check(ItemShape.from_bits("1111"))
	_all_same(t, bar, "条形")
	t.eq([_rots(bar), bar["land_shapes"]], [[0, 2, 2, 0], ["1111"]], "条形：四个初始方向都躺平；竖着的按迭代先碰到的横向落地（1 → 2、3 → 0）")
	t.eq((bar["rests"][1] as Dictionary)["why"], "wider", "竖条：距离并列，取更宽的")
	var cup := S.check(ItemShape.from_bits("101\n111"))
	_all_same(t, cup, "凹形")
	t.eq(cup["land_shapes"], ["101\n111"], "凹形：开口朝上落地（重心更低）")
	var gap := S.check(ItemShape.from_bits("1\n0\n1"))
	_all_same(t, gap, "非连通")
	t.eq([gap["valid"], gap["land_shapes"]], [true, ["101"]], "上下两格中间空：躺成横的 101")
	var framed := ItemShape.from_bits("000\n011\n010")
	var fr := S.check(framed)
	_all_same(t, fr, "留白边框")
	t.eq([Array(framed.cells), fr["cells"]], [[Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)], [Vector2i(0, 0), Vector2i(0, 1), Vector2i(1, 0)]], "留白边框：原始格带偏移，规范格集平移到原点")
	t.eq(framed.to_bits(0), "11\n10", "导出是规范化后的，边框去掉")
	var sq := S.check(ItemShape.from_bits("11\n11"))
	_all_same(t, sq, "对称方块")
	t.eq([_rots(sq), sq["distinct"]], [[0, 1, 2, 3], 1], "方块：哪个方向都不转，只有 1 个不同朝向")
	var tee := S.check(ItemShape.from_bits("111\n010"))
	_all_same(t, tee, "T 形")
	t.eq(tee["land_shapes"], ["010\n111"], "T 形：横杠朝下")
	var ell := S.check(ItemShape.from_bits("10\n10\n11"))
	_all_same(t, ell, "L 形")
	t.eq(ell["land_shapes"].size(), 1, "L 形：四个初始方向落成同一形状（%s）" % str(ell["land_shapes"]))
	# 重心等距的异宽：2 × 1 与 1 × 2 的同一块（距离都是 0.5），取更宽的
	var dom := S.check(ItemShape.from_bits("1\n1"))
	_all_same(t, dom, "竖两格")
	t.eq([_rots(dom), (dom["rests"][0] as Dictionary)["why"]], [[1, 1, 3, 3], "wider"], "竖两格：距离并列取更宽，0 → 1、2 → 3")
	var zz := S.check(ItemShape.from_bits("110\n011"))
	_all_same(t, zz, "Z 形")
	t.eq((zz["rests"][0] as Dictionary)["ties"], [0, 2], "Z 形：0 与 2 等距等宽并列，留在当前")
	t.eq(_rots(zz), [0, 1, 2, 3].map(func(c: int) -> int: return c if c % 2 == 0 else (c + 1) % 4), "Z 形：横着不动，竖着的转到下一个横向")


static func run_bits(t: TestCase) -> void:
	t.begin("MOD-375 · 四个初始方向导出再读回；空格写法；无效空形状")
	for text in ["1111", "101\n111", "111\n010", "10\n10\n11", "110\n011", "1\n0\n1"]:
		var s := ItemShape.from_bits(text)
		var r := S.check(s)
		var ok := true
		for row in r["rests"]:
			var back := ItemShape.from_bits(String(row["bits"]))
			if Array(back.cells_rotated(0)) != Array(s.cells_rotated(int(row["current"]))):
				ok = false
		t.check(ok and r["roundtrip"], "%s：四个方向导出再读回，规范格集逐向相等" % text.replace("\n", "/"))
		var lands := (r["rests"] as Array).map(func(x: Dictionary) -> String: return String(x["land"]))
		var backs := (r["rests"] as Array).map(func(x: Dictionary) -> String: return String(x["back_rest_cells"]))
		t.eq(backs, lands, "%s：读回的形状从 0 向落地，落成与原形状相同的格集" % text.replace("\n", "/"))
	var spaced := ItemShape.from_bits(" 1\n11")
	var zeros := ItemShape.from_bits("01\n11")
	t.eq([spaced.to_bits(0), zeros.to_bits(0)], ["10\n11", "01\n11"], "空格写法：行首空格被裁掉，「 1」读成「1」，与写成「01」的不是同一形状")
	var empty := ItemShape.new()
	empty.cells = [] as Array[Vector2i]
	var e := S.check(empty)
	t.eq([e["valid"], empty.to_bits(0), empty.center_of_mass(0), empty.rest_rotation(2), S.rest([], 2)["rot"]], [false, "", Vector2.ZERO, 2, 2], "空形状：无效、导出空串、重心 0、落地留在当前")
	var dup := ItemShape.new()
	dup.cells = [Vector2i(0, 0), Vector2i(0, 0)] as Array[Vector2i]
	t.eq([dup.is_valid(), dup.cell_count(), S.norm(Array(dup.cells)).size()], [false, 2, 2], "重复格：无效，格数照算 2")
