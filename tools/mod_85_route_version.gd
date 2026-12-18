## MOD-85 路标报价凭据的对照表（L2-07 演练真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_85_route_version.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const G := preload("res://core/run/mod_85/mod85_route.gd")
const SEED := 20261785


func run() -> void:
	var files := _files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := _files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _go(st: Dictionary, p: P07StarRerollPractice, cfg: Mod67Config, path: Array, req: String) -> Dictionary:
	var q := G.quote(st, p, cfg, path)
	return G.step(st, p, cfg, {"req": req, "ticket": q["ticket"], "path": path})


static func _chg(p: P07StarRerollPractice, cfg: Mod67Config, st: Dictionary, id: int, far: bool) -> void:
	Mod67Route.change(p, cfg, st["rec"], {"req": "c%d" % id, "id": id, "far": far})


## 一行：用 A 状态的凭据提交到 B 状态；再重报后走
static func _row(tag: String, sa: Dictionary, a: P07StarRerollPractice, ca: Mod67Config, sb: Dictionary, b: P07StarRerollPractice,
		cb: Mod67Config, path: Array) -> String:
	var q := G.quote(sa, a, ca, path)
	var same67 := Mod67Route.stamp(a) == Mod67Route.stamp(b)
	var c0 := b.travel().clock.total
	var m0 := b.markers().size()
	var r := G.step(sb, b, cb, {"req": "r_" + tag, "ticket": q["ticket"], "path": path})
	var paid := b.travel().clock.total - c0
	var cell := "—"
	if String(r["why"]) == G.X_STALE and bool(r["fresh"].get("ok", false)):
		var c1 := b.travel().clock.total
		var ok := G.step(sb, b, cb, {"req": "r2_" + tag, "ticket": r["fresh"]["ticket"], "path": path})
		cell = "%s，扣 %d（报 %d）" % ["走了" if bool(ok["ok"]) else String(ok["why"]), b.travel().clock.total - c1, int(r["fresh"]["total"])]
	return "| %s | %s | %s | %d | %d → %d | %s |" % [tag, "同" if same67 else "不同", String(r["why"]) if not bool(r["ok"]) else "走了", paid, m0,
		b.markers().size(), cell]


static func table() -> String:
	var on := Mod67Config.from({})
	var lines: Array[String] = ["## 旧凭据（A 状态报价，提交到 B 状态）", "", "| 情形 | MOD-67 戳 | 本层结果 | 当场扣时 | 路标数 | 重报后 |", "|---|---|---|---|---|---|"]
	var a := T.base(T.SM_MAIN)
	var b := T.base(T.SM_MAIN)
	var sa := G.fresh("T1")
	var sb := G.fresh("T1")
	for to in [3, 0, 2, 0]:
		_go(sa, a, on, [to], "a%d_%d" % [to, (sa["to"] as Dictionary).size()])
	for to in [2, 0, 3, 0]:
		_go(sb, b, on, [to], "b%d_%d" % [to, (sb["to"] as Dictionary).size()])
	lines.append(_row("同日志长度不同边", sa, a, on, sb, b, on, [3]))
	var c := T.base(T.SM_MAIN)
	var d := T.base(T.SM_MAIN)
	var sc := G.fresh("T1")
	var sd := G.fresh("T1")
	_chg(c, on, sc, 6, false)
	_chg(d, on, sd, 9, true)
	lines.append(_row("同位不同路标", sc, c, on, sd, d, on, [3]))
	var e := T.base(T.SM_MAIN)
	var se := G.fresh("T1")
	_chg(e, on, se, 6, false)
	lines.append(_row("报价后改配置", se, e, on, se, e, Mod67Config.from({"arrive.marker": false}), [3]))
	var f := T.base(T.SM_MAIN)
	var sf := G.fresh("T1")
	_chg(f, on, sf, 6, false)
	var save := f.to_dict()
	_go(sf, f, on, [3], "f1")
	var old := P.restore(JSON.parse_string(JSON.stringify(save)))
	lines.append(_row("读旧档", sf, f, on, sf, old, on, [6]))
	var g := T.base(T.SM_MAIN)
	var sg := G.fresh("T1")
	_chg(g, on, sg, 6, false)
	var g2 := P.restore(g.to_dict())
	Mod67Route.next_chapter(g2, on)
	lines.append(_row("跨章（路标过期）", sg, g, on, sg, g2, on, [3]))
	lines.append(_row("另一趟", sg, g, on, G.fresh("T2"), P.restore(g.to_dict()), on, [3]))
	lines.append_array(["", "## 一条路逐步走（改 6、9，报 3 → 6）", "", "| 步 | 凭据 | 结果 | 实扣 | 剩下要重报 | 累计时间 |", "|---|---|---|---|---|---|"])
	var h := T.base(T.SM_MAIN)
	var sh := G.fresh("T1")
	_chg(h, on, sh, 6, false)
	_chg(h, on, sh, 9, true)
	var q := G.quote(sh, h, on, [3, 6])
	var r1 := G.step(sh, h, on, {"req": "h1", "ticket": q["ticket"], "path": [3, 6]})
	lines.append("| 1 | 首报 | %s | %d | %s | %d |" % ["走了" if bool(r1["ok"]) else r1["why"], int(r1["actual"]["time"]), str(r1["rest"]), h.travel().clock.total])
	var r2 := G.step(sh, h, on, {"req": "h2", "ticket": q["ticket"], "path": [6]})
	lines.append("| 2 | 首报（旧） | %s | 0 | — | %d |" % [r2["why"], h.travel().clock.total])
	var r3 := G.step(sh, h, on, {"req": "h2", "ticket": r2["fresh"]["ticket"], "path": [6]})
	lines.append("| 2 | 重报 | %s | %d | %s | %d |" % ["走了" if bool(r3["ok"]) else r3["why"], int(r3["actual"]["time"]), str(r3["rest"]), h.travel().clock.total])
	var r4 := G.step(sh, h, on, {"req": "h2", "ticket": "x", "path": [6]})
	lines.append("| 2 | 同号重发 | 回原（%s） | %d | — | %d |" % [str(r4["replay"]), int(r4["actual"]["time"]), h.travel().clock.total])
	var r5 := G.step(sh, h, on, {"req": "h2", "ticket": "x", "path": [3]})
	lines.append("| 2 | 同号换目的地 | %s | 0 | — | %d |" % [r5["why"], h.travel().clock.total])
	var o := T.base(T.SM_MAIN)
	var so := G.fresh("T1")
	var r6 := G.step(so, o, Mod67Config.from({"route.quote": false}), {"req": "o1", "to": 3})
	lines.append("| 关报价 | 不带 | %s | %d | — | %d |" % ["走了" if bool(r6["ok"]) else r6["why"], int(r6["actual"]["time"]), o.travel().clock.total])
	return "\n".join(lines)
