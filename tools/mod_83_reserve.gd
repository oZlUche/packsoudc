## MOD-83 返程失手存份前后表（只读，不存档）：
##     godot --headless --path . --script res://tools/mod_83_reserve.gd > table.md
## 开关清单与调用点；同种子情形（开 / 关 / 先开后关 / 先关后开 / 未持）× 存份、计数、兑现、命中与账；存满再失手、
## 07S2 同点再试、无白材料、跨章、重发与旧戳。退出码 0（账与原演练对不上时 1）。
extends SceneTree

const T := preload("res://tests/run/test_p07_scavenger_return.gd")
const R := preload("res://core/run/faith/p07_scavenger_return.gd")
const M := preload("res://core/run/faith/p07_scavenger_return_maps.gd")
const P := preload("res://core/run/faith/p07_scavenger_return_practice.gd")
const K := preload("res://core/run/faith/p07_scavenger_return_cards.gd")
const OFF := {"return.reserve": false}

static var all_ok := true


func _init() -> void:
	var out: Array[String] = ["# MOD-83 返程失手存份和命中兑现（L2-08 演练 LOOP 图，MOD-69 之上）", "",
		"## 开关", "", "| 键 | 归属 | 牌 | 默认 | 依赖 | 存档 | 在 |", "|---|---|---|---|---|---|---|"]
	for e in Mod83Keys.inventory():
		out.append("| %s | %s | %s | %s | %s | %s | %s |" % [e["key"], e["owner"], e["card"], e["default"], str(e["dep"]), e["save"], e["present"]])
	out.append_array(["", "## 调用点", ""])
	for hp in Mod83Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in Mod83Reserve.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var s := T.seed_where({4: false, 1: false, 5: true, 9: true})
	var walk := [1, 4, 5, 4, 1, 0, 4, 5, 9, 8, 9]
	out.append_array(["", "## 同种子走 %s（4、1 落空，5、9 命中）" % str(walk), "",
		"| 情形 | 存份 | 存 | 兑 | 满 | 命中 | 发现件（不含记路） | 记路件 | 账 | 账 = 原演练 |", "|---|---|---|---|---|---|---|---|---|---|"])
	var cases := {"开": [{}, {}], "关": [OFF, OFF], "先开后关（到 1 后关）": [{}, OFF], "先关后开（到 1 后开）": [OFF, {}]}
	for name in cases:
		out.append(_case(name, s, walk, cases[name][0], cases[name][1], [K.P2]))
	out.append(_case("未持", s, walk, {}, {}, []))
	out.append_array(["", "## 其它情形", ""])
	var s4 := T.seed_where({4: false, 1: false, 5: false, 9: false, 8: true})
	var f := P.open(M.LOOP, [K.P2], {"seed": s4})
	var fb := Mod83Reserve.new_book()
	_walk(f, Mod83Config.from({}), fb, [1, 4, 5, 9, 8, 9, 5, 4, 1, 4, 8])
	out.append("- 存满再失手（4 处落空后 8 号命中）：%s；账 %s" % [_p2s(f), _acts(fb)])
	_ok(f, fb)
	var sa := T.seed_where({4: false, 1: false}, func(x: int) -> bool: return T.again_roll(x, 4) >= R.AGAIN_CHANCE)
	var a := P.open(M.LOOP, [K.S2, K.P2], {"seed": sa})
	var ab := Mod83Reserve.new_book()
	_walk(a, Mod83Config.from({}), ab, [1, 4, 5, 4])
	var before := _acts(ab)
	Mod83Reserve.again(a, Mod83Config.from({}), ab)
	_walk(a, Mod83Config.from({}), ab, [1])
	Mod83Reserve.pass_again(a, Mod83Config.from({}), ab)
	out.append("- 07S2 同点再试：初判落空等再试时账 %s；再试也空后、1 号不再找后账 %s；%s" % [before, _acts(ab), _p2s(a)])
	_ok(a, ab)
	var w := P.open(M.LOOP, [K.P2], {"seed": s})
	var wb := Mod83Reserve.new_book()
	_walk(w, Mod83Config.from({}), wb, [1, 4, 5, 4, 1])
	var pl: Dictionary = w.pool.duplicate(true)
	(pl[R.C_CRAFT] as Array)[0] = []
	w.pool = pl
	_walk(w, Mod83Config.from({}), wb, [0, 4, 5])
	out.append("- 无白材料（存 1 后去掉白色工料，5 号命中）：%s；账 %s" % [_p2s(w), _acts(wb)])
	_ok(w, wb)
	var sc := T.seed_where({4: false, 1: false, 5: true}, func(x: int) -> bool: return T.first(x, 4, 2) < R.CHANCE)
	var c := P.open(M.LOOP, [K.P2], {"seed": sc})
	var cb := Mod83Reserve.new_book()
	_walk(c, Mod83Config.from({}), cb, [1, 4, 5, 4, 1])
	c.record["p2"]["redeemed"]["1"] = 2
	_walk(c, Mod83Config.from({}), cb, [0, 4, 5])
	var c1 := _p2s(c)
	Mod83Reserve.next_chapter(c, Mod83Config.from({}), cb)
	_walk(c, Mod83Config.from({}), cb, [1, 4, 5, 4])
	out.append("- 跨章（构造第 1 章已兑两次）：第 1 章 5 号命中后 %s；第 2 章 4 号命中后 %s；账 %s" % [c1, _p2s(c), _acts(cb)])
	_ok(c, cb)
	var q := P.open(M.LOOP, [K.P2], {"seed": s})
	var qb := Mod83Reserve.new_book()
	_walk(q, Mod83Config.from({}), qb, [1, 4, 5])
	var st := String(Mod83Reserve.look(q, Mod83Config.from({}), qb)["stamp"])
	Mod83Reserve.step(q, Mod83Config.from({}), qb, 4, {"rid": "a", "stamp": st})
	var r2 := Mod83Reserve.step(q, Mod83Config.from({}), qb, 4, {"rid": "a", "stamp": st})
	var r3 := Mod83Reserve.step(q, Mod83Config.from({}), qb, 1, {"rid": "b", "stamp": st})
	out.append("- 重发与旧戳：同号重发 replay=%s、账 %s；旧戳 %s → %s" % [r2.get("replay", false), _acts(qb), st, r3["why"]])
	out.append("")
	out.append("账对得上：%s" % ("是" if all_ok else "否"))
	print("\n".join(out))
	quit(0 if all_ok else 1)


static func _walk(p: P07ScavengerReturnPractice, cfg: Mod83Config, book: Dictionary, ids: Array) -> void:
	for id in ids:
		Mod83Reserve.step(p, cfg, book, int(id))


static func _case(name: String, s: int, walk: Array, first: Dictionary, then: Dictionary, cards: Array) -> String:
	var p := P.open(M.LOOP, cards, {"seed": s})
	var book := Mod83Reserve.new_book()
	_walk(p, Mod83Config.from(first), book, walk.slice(0, 5))
	_walk(p, Mod83Config.from(then), book, walk.slice(5))
	var found: Array = []
	var extra: Array = []
	for b in p.record["batches"]:
		for u in (b as Dictionary)["uids"]:
			var tw: Dictionary = p.record["trace"][str(int(u))]
			(extra if String(tw["how"]) == "reserve" else found).append(String(tw["id"]))
	var d: Dictionary = p.record["p2"]
	var ok := _ok(p, book)
	return "| %s | %d | %d | %d | %d | %d | %s | %s | %s | %s |" % [name, int(d["stored"]), int(d["got"]), int(d["used"]), int(d["full"]), p.hits(),
		"、".join(found), "、".join(extra) if not extra.is_empty() else "—", _acts(book), "是" if ok else "否"]


static func _ok(p: P07ScavengerReturnPractice, book: Dictionary) -> bool:
	var ok := bool(Mod83Reserve.check(p, book)["ok"])
	all_ok = all_ok and ok
	return ok


static func _p2s(p: P07ScavengerReturnPractice) -> String:
	var d: Dictionary = p.record["p2"]
	return "存份 %d、存 %d、兑 %d、满 %d、各章兑 %s" % [int(d["stored"]), int(d["got"]), int(d["used"]), int(d["full"]), JSON.stringify(d["redeemed"])]


static func _acts(book: Dictionary) -> String:
	var out: Array = []
	for r in book["rows"]:
		out.append(("~" if bool(r["frozen"]) else "") + "%s@%d" % [String(r["act"]), int(r["node"])])
	return " ".join(out) if not out.is_empty() else "（空）"
