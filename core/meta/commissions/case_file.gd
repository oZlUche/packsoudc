## ENVOY-01：边境使团的案卷 —— 只读委托步骤里写的材料（[member CommissionStage.params]），不存状态。
##
## - 核对（目标 `compare`；到现场比对是 `verify`）：`left` / `right` 两份材料，各有 `title` 和同样条数的 `lines`，`odd` = 对不上的是第几条（0 起）。
##   写 `"stamp": true` 的是两枚印样（[method stamp]）：[constant SIDE] × [constant SIDE] 的格子，只有一格不一样，哪一格按存档定。
## - 证据（写在 `choose` 那一步）：`evidence` 每条 `{"text", "of": 哪份委托, "pick": 那份里选过什么才列出来}`（后两样不写 = 都列）。
## 中文写在键上，别的语言写在同名加 s 的字典里（`"text"` / `"texts": {"en": …}`）
class_name CaseFile
extends RefCounted

## 印样一边几格
const SIDE := 7
## 随手盖出来的缺口和墨点有几处（两枚一样，不然一眼就看出来）
const FLAWS := 6


static func is_stamp(params: Dictionary) -> bool:
	return bool(params.get("stamp", false))


## 印样按存档定：换一份存档换一枚，反复打开不变
static func seed_of(meta: MetaState, id: StringName) -> int:
	return hash([meta.market_seed if meta != null else 0, "case", String(id)])


static func odd(params: Dictionary, seed_: int) -> int:
	return int(stamp(seed_)["odd"]) if is_stamp(params) else int(params.get("odd", -1))


## 一份材料的几条（[param side] = left / right）
static func lines(params: Dictionary, side: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for row in (params.get(side, {}) as Dictionary).get("lines", []):
		out.append(Commissions.words(row))
	return out


## 两枚印：{"left": 每格有没有印泥, "right": 同, "odd": 不一样的那一格}
static func stamp(seed_: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var left: Array[bool] = []
	left.resize(SIDE * SIDE)
	@warning_ignore("integer_division")
	var half := SIDE / 2
	for y in SIDE:
		for x in half + 1:     # 左右对称，像一枚徽记；外圈是边框
			var on := x == 0 or y == 0 or y == SIDE - 1 or rng.randf() < 0.5
			left[y * SIDE + x] = on
			left[y * SIDE + SIDE - 1 - x] = on
	for _i in FLAWS:
		var at := rng.randi_range(0, left.size() - 1)
		left[at] = not left[at]
	var right := left.duplicate()
	var miss := rng.randi_range(0, left.size() - 1)
	right[miss] = not right[miss]
	return {"left": left, "right": right, "odd": miss}


## 裁决时摆出来的证据：少取的那一条不列
static func evidence(book: CommissionBook, params: Dictionary) -> PackedStringArray:
	var out: PackedStringArray = []
	for row: Dictionary in params.get("evidence", []):
		var of := StringName(String(row.get("of", "")))
		if of == &"" or String(book.entry(of).get("pick", "")) == String(row.get("pick", "")):
			out.append(Commissions.words(row))
	return out


## 材料写得对不对（导入时查）。返回问题，空 = 没问题
static func problem(goal: StringName, params: Dictionary) -> String:
	match goal:
		&"compare", &"verify":
			if is_stamp(params):
				return ""
			var n := lines(params, "left").size()
			if n < 2 or lines(params, "right").size() != n or int(params.get("odd", -1)) < 0 or int(params.get("odd", -1)) >= n:
				return "两份材料要一样多条（至少两条），odd 写第几条对不上（0 起）"
		&"testify":
			if String(params.get("relic", "")) == "" or String(params.get("rubbing", "")) == "":
				return "取证要写 relic 和 rubbing"
	return ""
