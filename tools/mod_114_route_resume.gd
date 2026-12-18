## MOD-114 多步路线续接与途中遇敌的对照表（大地试摆演练地图 SM_MAIN 真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_114_route_resume.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const T := preload("res://core/run/faith/p07_trial_waymark.gd")
const P := preload("res://core/run/faith/p07_star_reroll_practice.gd")
const G := preload("res://core/run/mod_85/mod85_route.gd")
const R := preload("res://core/run/mod_114/mod114_resume.gd")
const SEED := 20261814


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


static func _copy(p: P07StarRerollPractice) -> P07StarRerollPractice:
	return P.restore(JSON.parse_string(JSON.stringify(p.to_dict())))


## 一步的短记：成 → 「到 N（耗 t[，路标][，进战斗]）」；否则拒因
static func _say(r: Dictionary, p: P07StarRerollPractice) -> String:
	if bool(r.get("replay", false)):
		return "重放"
	if not bool(r["ok"]):
		return String(r["why"])
	var s := "到 %d 耗 %d" % [p.here(), int(r["actual"]["time"])]
	if int(r["actual"]["marker"]) >= 0:
		s += " 路标"
	if bool(r.get("paused", false)):
		s += " 进战斗"
	return s


static func _line(tag: String, steps: Array, p: P07StarRerollPractice, quoted: int, t0: int, m0: int) -> String:
	return "| %s | %s | %d | %d | %d | %d |" % [tag, " → ".join(steps), quoted, p.travel().clock.total - t0, m0 - p.markers().size(), p.here()]


static func table() -> String:
	var rows: Array[String] = ["| 情形 | 逐步 | 首报合计 | 实耗合计 | 用掉路标 | 终点 |", "|---|---|---|---|---|---|"]
	var cfg := Mod67Config.from({})
	# 连续三步
	var p := T.base(T.SM_MAIN)
	var st := R.fresh("T1")
	var q := int(R.plan(st, p, cfg, [2, 4, 8])["quote"]["total"])
	var t0 := p.travel().clock.total
	var m0 := p.markers().size()
	var s: Array = []
	for i in 3:
		var r := R.go(st, p, cfg, "a%d" % i)
		s.append(_say(r, p) + ("（自动续报）" if r.has("next") and bool(r["next"].get("auto", false)) else ""))
	s.append(_say(R.go(st, p, cfg, "a2"), p))
	rows.append(_line("实际地图连续三步 + 同号重发", s, p, q, t0, m0))
	# 走后存读
	p = T.base(T.SM_MAIN)
	st = R.fresh("T1")
	q = int(R.plan(st, p, cfg, [2, 4, 8])["quote"]["total"])
	t0 = p.travel().clock.total
	s = [_say(R.go(st, p, cfg, "b0"), p)]
	for k in 2:
		st = R.from_dict(JSON.parse_string(JSON.stringify(R.to_dict(st))))
		p = _copy(p)
		s.append("读回")
		s.append(_say(R.go(st, p, cfg, "b%d" % (k + 1)), p))
	rows.append(_line("走后两轮存读", s, p, q, t0, 0))
	# 遇敌后改路
	p = T.base(T.SM_MAIN)
	st = R.fresh("T1")
	q = int(R.plan(st, p, cfg, [3, 6, 9])["quote"]["total"])
	t0 = p.travel().clock.total
	s = []
	for i in 3:
		var r := R.go(st, p, cfg, "f%d" % i)
		s.append(_say(r, p))
		if bool(r.get("paused", false)):
			break
	s.append("战中走：" + String(R.go(st, p, cfg, "x")["why"]))
	R.fight_done(st, p, cfg)
	s.append("战后改去 7")
	R.plan(st, p, cfg, [7])
	s.append(_say(R.go(st, p, cfg, "g"), p))
	rows.append(_line("途中遇敌、战后改路", s, p, q, t0, 0))
	# 余程变了（报价后标路标）
	p = T.base(T.SM_MAIN)
	st = R.fresh("T1")
	q = int(R.plan(st, p, cfg, [2, 0, 1])["quote"]["total"])
	t0 = p.travel().clock.total
	s = [_say(R.go(st, p, cfg, "d0"), p)]
	Mod67Route.change(p, cfg, st["m85"]["rec"], {"req": "star", "id": 1, "far": false})
	m0 = p.markers().size()
	s.append("标路标后续报：" + String(R.next(st, p, cfg)["why"]))
	s.append("旧确认：" + String(R.go(st, p, cfg, "d1")["why"]))
	R.accept(st)
	s.append(_say(R.go(st, p, cfg, "d1"), p))
	s.append(_say(R.go(st, p, cfg, "d2"), p))
	rows.append(_line("余程报价变了、确认新报价", s, p, q, t0, m0))
	# 换章
	p = T.base(T.SM_MAIN)
	st = R.fresh("T1")
	q = int(R.plan(st, p, cfg, [2, 4])["quote"]["total"])
	t0 = p.travel().clock.total
	Mod67Route.next_chapter(p, cfg)
	rows.append(_line("报价后换章", ["换章", String(R.go(st, p, cfg, "c")["why"])], p, q, t0, 0))
	# 关报价 → 普通行走
	var off := Mod67Config.from({"route.quote": false})
	p = T.base(T.SM_MAIN)
	st = R.fresh("T1")
	t0 = p.travel().clock.total
	s = ["计划：" + String(R.plan(st, p, off, [2, 4])["why"]), _say(R.walk(st, p, off, "w", 2), p)]
	rows.append(_line("关报价、普通行走", s, p, 0, t0, 0))
	# 手动走开
	p = T.base(T.SM_MAIN)
	st = R.fresh("T1")
	q = int(R.plan(st, p, cfg, [2, 4, 8])["quote"]["total"])
	t0 = p.travel().clock.total
	var side := G.quote(st["m85"], p, cfg, [3])
	G.step(st["m85"], p, cfg, {"req": "side", "ticket": side["ticket"], "path": [3]})
	rows.append(_line("报价后手动走去别处", ["手动到 3", String(R.go(st, p, cfg, "m")["why"])], p, q, t0, 0))
	return "\n".join(rows)
