## MOD-28 眼力与暗记预告两键的对照表（L2-15 原池真跑，隔离样本，不存档、不碰实局支付与战利品）：
##     godot --headless --path . --script res://tools/mod_28_theft.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_28/mod28_theft_keys.gd")
const R := preload("res://core/run/mod_28/mod28_theft_rules.gd")
const P := preload("res://core/run/faith/p07_theft_pool.gd")
const PR := preload("res://core/run/faith/p07_theft_pool_practice.gd")

const ENEMY := "s1:R1:m1:EX"
const BATCH := "s1:R1:m1:EX:loot"
const SEED := 20261728
const OK_ROWS: Array = [["shortsword", 41], ["shortsword", 42], ["salve", 43]]
const BAN_ROWS: Array = [["bag_small", 44], ["ticket_standard", 45]]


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


static func pool(n: int) -> Dictionary:
	var entries: Array = []
	for i in n:
		entries.append(P.entry_of_def(PR.item_def(String(OK_ROWS[i][0])), int(OK_ROWS[i][1]), BATCH))
	for row in BAN_ROWS:
		entries.append(P.entry_of_def(PR.item_def(String(row[0])), int(row[1]), BATCH))
	return P.lock(ENEMY, BATCH, entries, SEED)


static func _name(s: Dictionary, k: String) -> String:
	return "%s#%d" % [String(P.entry(s, k)["id"]), int(P.entry(s, k)["uid"])]


static func _names(s: Dictionary, ks: Array) -> String:
	var out: PackedStringArray = []
	for k in ks:
		out.append(_name(s, String(k)))
	return ", ".join(out) if not out.is_empty() else "—"


static func table() -> String:
	var lines: Array[String] = ["## 四列矩阵（同种子 %d；池里另有禁物小包、制式券；持眼力、暗记 1）" % SEED, "",
		"| 池 | 眼力键 | 预告键 | 预告 | 理由 | 候选 | 收费 | 选 | 已取 | 剩余 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for n in 4:
		for e in [true, false]:
			for m in [true, false]:
				var res := K.resolve({K.EYE_KEY: e, K.MARK_KEY: m})
				var s0 := pool(n)
				var look := R.mark_look(res, s0, 1)
				var r := R.submit(res, s0, R.ticket(res, s0, "h1", 1, true), {"left": 3, "has_eye": true})
				var s1: Dictionary = r["state"]
				var offer: Array = r["res"].get("offer", [])
				var chosen := "—"
				if not offer.is_empty():
					var k := String(offer[offer.size() - 1])
					var got := R.pick(s1, {"enemy": ENEMY, "enc": 1}, 1, BATCH, int(P.entry(s1, k)["uid"]))
					s1 = got["state"]
					chosen = _name(s1, k)
				var taken: Array = []
				for t in s1["taken"]:
					taken.append(String((t as Dictionary)["key"]))
				lines.append("| %d | %s | %s | %s | %s | %s | %d | %s | %s | %s |" % [n, "开" if e else "关", "开" if m else "关",
					String(look["tier"]) if String(look["tier"]) != "" else "—", String(look["why"]) if look["why"] != "" else "通过",
					_names(s0, offer), int(r["res"].get("pay", 0)), chosen, _names(s1, taken), _names(s1, s1["pool"])])
	lines.append_array(["", "## 缺键与坏值", "", "| 配置 | 开发覆盖 | 眼力键 | 预告键 |", "|---|---|---|---|"])
	var cases: Array = [[{}, {}], [{K.EYE_KEY: "yes"}, {}], [{K.MARK_KEY: 0}, {}], [{}, {K.MARK_KEY: false}], [{K.EYE_KEY: false}, {K.EYE_KEY: true}]]
	for c in cases:
		var r := K.resolve(c[0], c[1])
		var cell := func(key: String) -> String:
			return ("开" if K.on(r, key) else "关") + ("" if K.why(r, key) == "" else "（%s）" % K.why(r, key))
		lines.append("| %s | %s | %s | %s |" % [JSON.stringify(c[0]), JSON.stringify(c[1]), cell.call(K.EYE_KEY), cell.call(K.MARK_KEY)])
	lines.append_array(["", "## 首手预告 A、眼力选 B、A 留池；关后重发与两次读回", "", "| 步 | 结果 | 候选 / 选 | 收费 | 手序 | 版本 | 剩余 |", "|---|---|---|---|---|---|---|"])
	var on := K.resolve({})
	var off := K.resolve({K.EYE_KEY: false, K.MARK_KEY: false})
	var s := pool(3)
	var add := func(label: String, st: Dictionary, r: Dictionary, what: String) -> void:
		lines.append("| %s | %s | %s | %d | %d | %d | %s |" % [label, "通过" if bool(r["ok"]) else String(r["why"]), what,
			int(r["res"].get("pay", 0)) if r["res"] is Dictionary else 0, int(st["hand"]), int(st["ver"]), _names(st, st["pool"])])
	lines.append("| 预告 | 通过 | 首件档位 %s | 0 | 0 | 0 | %s |" % [String(R.mark_look(on, s, 1)["tier"]), _names(s, s["pool"])])
	var tk := R.ticket(on, s, "h1", 1, true)
	var stale := R.submit(K.resolve({K.EYE_KEY: false}), s, tk, {"left": 3, "has_eye": true})
	add.call("眼力关后交旧单", stale["state"], stale, "—")
	var r1 := R.submit(on, s, tk, {"left": 3, "has_eye": true})
	s = r1["state"]
	add.call("开着交单", s, r1, _names(s, r1["res"]["offer"]))
	var again := R.submit(off, s, tk, {"left": 3, "has_eye": true})
	add.call("两键关后原封重发", again["state"], again, _names(s, again["res"]["offer"]))
	s = P.read_back(P.read_back(s))
	var b := String(r1["res"]["offer"][1])
	var pk := R.pick(s, {"enemy": ENEMY, "enc": 1}, 1, BATCH, int(P.entry(s, b)["uid"]))
	s = pk["state"]
	add.call("两次读回后选 B", s, pk, _name(s, b))
	var pk2 := R.pick(s, {"enemy": ENEMY, "enc": 1}, 1, BATCH, int(P.entry(s, String(r1["res"]["offer"][0]))["uid"]))
	add.call("再选 A", s, pk2, "—")
	var dr := P.drop(s, b)
	s = dr["state"]
	add.call("丢掉 B", s, dr, "已取原始格 %d" % P.taken_cells(s, 1))
	return "\n".join(lines)
