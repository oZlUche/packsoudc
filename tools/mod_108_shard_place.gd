## MOD-108 战后装备破损与碎片落地前后表（只读，在内存棋盘与地面上跑）：
##     godot --headless --path . --script res://tools/mod_108_shard_place.gd > table.md
## 调用点；各情形逐件列碎片 UID、归属与位置、改名；与 MOD-96 原样提交（原 shatter）对照；通知、重放、退回。退出码 0。
extends SceneTree

const T := preload("res://tests/run/test_mod_108_place.gd")
const T96 := preload("res://tests/run/test_mod_96_gear_commit.gd")
const P := preload("res://core/run/mod_108/mod108_place.gd")

var _dbv: ItemDatabase = null


func _db_of() -> ItemDatabase:
	return _dbv


func _rows(r: Dictionary) -> String:
	if not r.has("batch"):
		return String(r["why"])
	var rows: Array = r["batch"]["rows"]
	if rows.is_empty():
		return "（无破损）"
	return "；".join(rows.map(func(x: Dictionary) -> String:
		var where := "背包(%d,%d)" % [int(x["at"][0]), int(x["at"][1])] if x["result"] == "board" else ("地面第 %d 件" % int(x["ground_index"]) if x["result"] == "ground" else ("原位(%d,%d)" % [int(x["at"][0]), int(x["at"][1])] if x["result"] == "kept" else "没了"))
		return "%s → %s %s%s · %s → %s" % [x["key"], x["result"], ("碎片 %d %s " % [int(x["shard_uid"]), x["shard"]]) if int(x["shard_uid"]) >= 0 else "", where, P.label(x, _db_of(), "before"), P.label(x, _db_of(), "after")]))


func _init() -> void:
	var out: Array[String] = ["# MOD-108 战后装备破损与碎片落地（MOD-96 一致提交 + 原 WearModule.shatter，真实背包棋盘与地面）", "", "## 调用点", ""]
	for hp in Mod108Run.HOST_POINTS:
		out.append("- %s → `%s`" % [hp["at"], hp["use"]])
	for b in P.BLOCKED:
		out.append("- 宿主需要：%s（%s）" % [b["need"], b["at"]])
	var db := T._db()
	_dbv = db
	out.append_array(["", "## 情形（晶石 A 碎成竖两格碎片、晶石 B 没写换件；都剩 1 次、都供能）", "", "| 情形 | 安置（场@UID → 结果 碎片 位置 · 改名） | 军功 | 地面件数 | 与 MOD-96 原样同 |", "|---|---|---|---|---|"])
	var cases := [["满包落地（A 下面一格挡着）", true, false, false, {}], ["腾一格（不挡）", false, false, false, {}], ["挡着 + 地面满（容量 1 已占）", true, true, false, {}],
		["免损背包", true, false, true, {}], ["关耐久 items.wear", true, false, false, {"items.wear": false}]]
	var n := 0
	for c in cases:
		n += 1
		var board := T._board(db, c[1], c[3])
		var g := T._ground(c[2])
		var r: Dictionary = T._go(board, db, g, "t%d" % n, c[4])[0]
		var twin := T._board(db, c[1], c[3])
		var tg := T._ground(c[2])
		var cfg := T96._cfg(c[4])
		Mod96Commit.commit(twin, db, cfg, Mod96Commit.new_book(), T96._open(twin, cfg, "t%d" % n), T96._f("t%d" % n), [], Callable(), {"ground": tg})
		var same := P.board_digest(twin).map(func(x: Dictionary) -> Array: return [x["def"], x["at"], x["charges"], x["honor"]]) == P.board_digest(board).map(func(x: Dictionary) -> Array: return [x["def"], x["at"], x["charges"], x["honor"]]) \
			and P.ground_digest(tg).map(func(x: Dictionary) -> String: return x["def"]) == P.ground_digest(g).map(func(x: Dictionary) -> String: return x["def"])
		out.append("| %s | %s | %s | %d | %s |" % [c[0], _rows(r), str(r["batch"]["honor"]) if r.has("batch") else "—", g.item_count(), str(same)])
	var b0 := T._board(db, true)
	var r0: Dictionary = T._go(b0, db, T._ground(), "t9", {"items.gear_commit": false})[0]
	out.append("| 关一致提交 items.gear_commit | %s（交原 MOD-08 逐件写） | — | — | — |" % r0["why"])

	out.append_array(["", "## 通知、重放与退回", "", "| 步 | 结果 | 发出 | 背包地面不变 |", "|---|---|---|---|"])
	var bm := T._board(db, true)
	var gm := T._ground()
	var mu: Array = T._go(bm, db, gm, "n0", {}, {"show": false, "send": T96._sender({})})
	out.append("| 演出关结算 n0 | %s | %d | — |" % [mu[0]["why"] if mu[0]["why"] != "" else "过", int(mu[0]["sent"])])
	var mu2 := P.settle(bm, db, mu[5], mu[1], mu[2], mu[4], T96._f("n0"), mu[3], {"ground": gm, "send": T96._sender({})})
	out.append("| 演出开回来再读 n0（不追播，留档 %d 条 muted） | %s | %d（剩 %d） | — |" % [(mu[1]["notices"] as Dictionary).values().filter(func(note: Dictionary) -> bool: return bool(note.get("muted", false))).size(), mu2["why"], int(mu2["sent"]), Mod96Commit.pending(mu[1]).size()])
	var bon := T._board(db, true)
	var gon := T._ground()
	var box := {}
	var on: Array = T._go(bon, db, gon, "n1", {}, {"send": T96._sender(box, 1)})
	var st := T._state(bon, gon)
	out.append("| 演出开结算 n1、第一条回调失败 | %s | %d（剩 %d） | — |" % [on[0]["why"] if on[0]["why"] != "" else "过", int(on[0]["sent"]), Mod96Commit.pending(on[1]).size()])
	var bk := Mod108Run.round_trip(Mod108Run.round_trip(on[2]))
	var c96 := Mod96Run.round_trip(on[5], on[1])
	var a2 := P.settle(bon, db, c96[0], c96[1], bk, on[4], T96._f("n1"), on[3], {"ground": gon, "send": T96._sender(box)})
	out.append("| 两轮存读后重试 | %s | %d（剩 %d） | %s |" % [a2["why"], int(a2["sent"]), Mod96Commit.pending(c96[1]).size(), str(T._state(bon, gon) == st)])
	out.append("| 批与读回一致 | %s | — | — |" % str(a2["batch"] == on[0]["batch"]))
	var bx := T._board(db, true)
	var gx := T._ground()
	var s0 := T._state(bx, gx)
	var cfg0 := T96._cfg()
	var b96 := Mod96Commit.new_book()
	var bkx := P.new_book()
	var ap: Array = []
	var opx := T96._open(bx, cfg0, "n2")
	var rx := P.settle(bx, db, cfg0, b96, bkx, opx, T96._f("n2"), ap, {"ground": gx, "break_check": "inject"})
	out.append("| 写完核对不过（注入） | %s | 0 | %s（回执本空 %s，事件账空 %s） |" % [rx["why"], str(T._state(bx, gx) == s0), str((b96["done"] as Dictionary).is_empty()), str(ap.is_empty())])
	var ry := P.settle(bx, db, cfg0, b96, bkx, opx, T96._f("n2"), ap, {"ground": gx})
	out.append("| 再结算 | %s | — | 地面 %d 件 |" % [ry["why"] if ry["why"] != "" else "过", gx.item_count()])
	print("\n".join(out))
	quit(0)
