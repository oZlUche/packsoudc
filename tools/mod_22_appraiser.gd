## MOD-22 鉴宝两键的对照表（同种子四组合 + 调用表；演练服务真跑，不存档）：
##     godot --headless --path . --script res://tools/mod_22_appraiser.gd -- --table
## 退出 0 = 表写完了，且物品编号计数、全局随机流、user:// 下的文件都和之前一样。
extends CliTool

const K := preload("res://core/run/mod_22/mod22_appraiser_keys.gd")
const G := preload("res://core/run/mod_22/mod22_appraiser_gate.gd")
const A := preload("res://core/run/faith/p07_appraiser_check_appraise.gd")
const PT := preload("res://tools/p07/p07_appraiser_check.gd")

const SEED := 20261722
const TRIP := 4242


func run() -> void:
	var files := PT.user_files()
	seed(SEED)
	var want := randi()
	seed(SEED)
	var uid0 := ItemInstance._next_uid
	print(table())
	var same_rand := randi() == want
	var same_uid := ItemInstance._next_uid == uid0
	var same_files := PT.user_files() == files
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s" % ["不变" if same_rand else "有变", "不变" if same_uid else "有变",
		"不变" if same_files else "有变"])
	finish(0 if same_rand and same_uid and same_files else 1)


static func _shown(p: P07AppraiserCheckPractice) -> String:
	var ids: Array[String] = []
	for r in A.shown(p.record):
		ids.append("%s %s" % [String(r["id"]), str(r.get("value", ""))])
	return " / ".join(ids) if not ids.is_empty() else "—"


static func _st(p: P07AppraiserCheckPractice) -> String:
	return p.appraise_state() if p.appraise_state() != "" else "idle"


static func _w(why: String) -> String:
	return "通过" if why == "" else why


static func table() -> String:
	var lines: Array[String] = ["## 同种子（%d）四组合：预查 sw_a 槽 0 → 鉴定 sw_b 槽 0（08S2）→ 采用第 1 条" % TRIP, "",
		"| 预查键 | 鉴定键 | 预查 | 剩余预查 | 预查记录数 | 鉴定 | 揭晓 | 采用 | 鉴定状态 | 动作数 |", "|---|---|---|---|---|---|---|---|---|---|"]
	for c in [true, false]:
		for a in [true, false]:
			var res := K.resolve({K.CHECK_KEY: c, K.APPRAISE_KEY: a})
			var p := P07AppraiserCheckPractice.open(["08P1", "08S2"], {"cat": "numeric", "seed": TRIP})
			var w1 := G.check(p, res, p.uid_of("sw_a"), [0])
			var w2 := G.appraise(p, res, p.uid_of("sw_b"), 0, {"s2": true})
			var shown := _shown(p)
			var w3 := G.appraise_take(p, res, 0)
			lines.append("| %s | %s | %s | %d | %d | %s | %s | %s | %s | %d |" % ["开" if c else "关", "开" if a else "关", _w(w1), p.left(),
				(p.record["checks"] as Array).size(), _w(w2), shown, _w(w3), _st(p), p.acts.size()])
	lines.append_array(["", "## 揭晓后关鉴定：收尾一次", "", "| 步 | 结果 | 鉴定状态 | 剩余待选 |", "|---|---|---|---|"])
	var on := K.resolve({})
	var off := K.resolve({K.APPRAISE_KEY: false})
	var q := P07AppraiserCheckPractice.open(["08S1", "08S2", "08S3"], {"seed": TRIP})
	var u := q.uid_of("sw_a")
	var steps: Array = [["开着鉴定 sw_a 槽 0（08S2）", func() -> String: return G.appraise(q, on, u, 0, {"s2": true})],
		["关后重抽", func() -> String: return G.appraise(q, off, u, 0)],
		["关后预查（待选优先）", func() -> String: return G.check(q, on, q.uid_of("sw_b"), [0])],
		["关后采用第 9 条", func() -> String: return G.appraise_take(q, off, 9)],
		["关后采用第 2 条", func() -> String: return G.appraise_take(q, off, 1)],
		["再采用一次", func() -> String: return G.appraise_take(q, off, 0)],
		["开回后再鉴定", func() -> String: return G.appraise(q, on, q.uid_of("sw_b"), 0)]]
	for s in steps:
		var why: String = (s[1] as Callable).call()
		lines.append("| %s | %s | %s | %s |" % [s[0], _w(why), _st(q), _shown(q)])
	lines.append_array(["", "## 键的解析", "", "| 配置 | 开发覆盖 | 预查键 | 鉴定键 |", "|---|---|---|---|"])
	var cases: Array = [[{}, {}], [{K.CHECK_KEY: false}, {}], [{K.APPRAISE_KEY: "yes"}, {}], [{}, {K.APPRAISE_KEY: false}],
		[{K.CHECK_KEY: false}, {K.CHECK_KEY: true}]]
	for cs in cases:
		var r := K.resolve(cs[0], cs[1])
		var cell := func(key: String) -> String:
			return ("开" if K.on(r, key) else "关") + ("" if K.why(r, key) == "" else "（%s）" % K.why(r, key))
		lines.append("| %s | %s | %s | %s |" % [JSON.stringify(cs[0]), JSON.stringify(cs[1]), cell.call(K.CHECK_KEY), cell.call(K.APPRAISE_KEY)])
	return "\n".join(lines)
