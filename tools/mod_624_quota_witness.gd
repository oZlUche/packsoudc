## MOD-624 环图补缺时路线最低占比与必须型的限制（只读：不改生成器、配置文件、选点，不写预设与存档）：
##     godot --headless --path . --script res://tools/mod_624_quota_witness.gd -- --table
##     ... -- --table --roots=20 --budget=20000
## 先列手摆小图（四种做法的序列与终态、分类、原补缺 60 个种子的成 / 卡住 / 缺、暴力全列举是否一致）；
## 再在自由模式中型、大型上按几种「加压」配额取样，每个根种子照原 generate 的循环一次次试，
## 记首个受阻步骤、证人分类、合法替代序列或预算耗尽，并与原生成器逐次比对是否出图、拒因、类型与随机状态。
## 退出 0 = 小图证人与暴力一致，且所有跑了原生成器的尝试与副本逐次相同，本进程随机流、物品编号、user:// 不变。
extends CliTool

const SEED := 20266240
const STRESSES := [
	["精英 1", {"elite": [1, 2]}],
	["精英 3", {"elite": [3, 3]}],
	["精英 2", {"elite": [2, 2]}],
	["休息 1 精英 2", {"rest": [1, 1], "elite": [2, 2]}],
]
const SCALES := [&"medium", &"large"]

var _files0: Array = []
var _want := 0
var _uid0 := 0
var _roots := 40
var _budget := 20000
var _jobs: Array = []
var _lines: PackedStringArray = []
var _ok := true
var _sum := {}
var _begun := false


func run() -> void:
	_files0 = _files()
	seed(SEED)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	var opts := split_args(OS.get_cmdline_user_args())["opts"] as Dictionary
	_roots = int(opts.get("roots", "40"))
	_budget = int(opts.get("budget", "20000"))
	for sc in SCALES:
		for st in STRESSES:
			for k in _roots:
				_jobs.append({"scale": sc, "stress": st, "seed": 6240000 + k})


func tick(_delta: float) -> bool:
	if not _begun:
		_begun = true
		_cases()
		_lines.append("## 生成器取样（自由模式，每环配额加压；根种子 6240000 起 %d 个；预算 %d）" % [_roots, _budget])
		_lines.append("")
		_lines.append("| 规模 | 加压 | 根种子 | 尝试 | 结果 | 首个受阻 | 环大小 | 证人分类 | 原样 序列 / 终态 | 只放宽占比 | 只放宽必须型 | 都放宽 | 原样序列 | 拒因（缺的那一型） | 原生成器 |")
		_lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		return false
	if _jobs.is_empty():
		_end()
		return false
	var j: Dictionary = _jobs.pop_front()
	var cfg := Mod624Survey.config(j["scale"], j["stress"][1])
	var r := Mod624Survey.root(cfg, int(j["seed"]), MapGenerator.MAX_ATTEMPTS, _budget)
	_row(j, r)
	return false


func _cases() -> void:
	_lines.append("## 手摆小图（第 1 环；原补缺跑 60 个种子）")
	_lines.append("")
	_lines.append("| 例 | 说明 | 原补缺 成 / 卡住 / 缺 | 原样 序列 / 终态 | 只放宽占比 | 只放宽必须型 | 都放宽 | 分类 | 原样序列 | 拒因 | 暴力一致 |")
	_lines.append("|---|---|---|---|---|---|---|---|---|---|---|")
	for n in Mod624Cases.names():
		var c := Mod624Cases.build(n)
		var j := Mod624Witness.judge(c["typer"], 1, c["types"], _budget)
		var agree := true
		for v in Mod624Witness.VARIANTS:
			var c2 := Mod624Cases.build(n)
			var typ: Mod624Typer = c2["typer"]
			Mod624Witness.set_variant(typ, v)
			agree = agree and (Mod624Cases.brute_sequence(typ, 1, 6) == (String(j["rows"][v]["seq"]) == Mod624Witness.FOUND))
			agree = agree and (Mod624Cases.brute_terminal(typ, 1) == (String(j["rows"][v]["end"]) == Mod624Witness.FOUND))
		_ok = _ok and agree
		var fr := Mod624Cases.fill_rate(n, 60)
		_lines.append("| %s | %s | %d / %d / %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [n, c["note"], fr["ok"], fr["stall"], fr["short"],
			_pair(j, "原样"), _pair(j, "只放宽占比"), _pair(j, "只放宽必须型"), _pair(j, "都放宽"), j["kind"],
			_seq(j["rows"]["原样"]["seq_steps"]), _block(j["blockers"]), "是" if agree else "否"])
	_lines.append("")


static func _pair(j: Dictionary, v: String) -> String:
	return "%s / %s" % [j["rows"][v]["seq"], j["rows"][v]["end"]]


static func _seq(seq: Array) -> String:
	if seq.is_empty():
		return "—"
	return "、".join(seq.map(func(st): return "%d→%s" % [int(st[0]), st[1]]))


static func _block(b: Dictionary) -> String:
	var parts: PackedStringArray = []
	for t in b:
		var tally: Dictionary = b[t]
		var ks: Array = tally.keys()
		ks.sort()
		parts.append("%s：%s" % [t, "、".join(ks.map(func(k): return "%s %d" % [k, int(tally[k])]))])
	return "；".join(parts) if not parts.is_empty() else "—"


func _row(j: Dictionary, r: Dictionary) -> void:
	var rows: Array = r["rows"]
	var res := "第 %d 次成" % (int(r["ok_at"]) + 1) if int(r["ok_at"]) >= 0 else ("第 %d 次卡死" % (int(r["stall_at"]) + 1) if int(r["stall_at"]) >= 0 else "%d 次都没成" % rows.size())
	var w: Dictionary = r["witness"]
	var orig_txt := "逐次相同" if bool(r["same"]) else "有不同"
	if int(r["stall_at"]) >= 0:
		orig_txt += "（卡死那次不跑）"
	_ok = _ok and bool(r["same"])
	var key := "%s·%s" % [j["scale"], j["stress"][0]]
	var s: Dictionary = _sum.get_or_add(key, {"roots": 0, "ok": 0, "stall": 0, "fail": 0, "witness": 0, "kinds": {}, "attempts": 0, "block": {}, "unknown": 0})
	s["roots"] = int(s["roots"]) + 1
	s["attempts"] = int(s["attempts"]) + rows.size()
	if int(r["ok_at"]) >= 0:
		s["ok"] = int(s["ok"]) + 1
	elif int(r["stall_at"]) >= 0:
		s["stall"] = int(s["stall"]) + 1
	else:
		s["fail"] = int(s["fail"]) + 1
	if w.is_empty():
		_lines.append("| %s | %s | %d | %d | %s | — | — | — | — | — | — | — | — | — | %s |" % [j["scale"], j["stress"][0], int(j["seed"]), rows.size(), res, orig_txt])
		return
	s["witness"] = int(s["witness"]) + 1
	(s["kinds"] as Dictionary)[w["kind"]] = int((s["kinds"] as Dictionary).get(w["kind"], 0)) + 1
	if String(w["kind"]).begins_with("未知"):
		s["unknown"] = int(s["unknown"]) + 1
	var tally: Dictionary = (w["blockers"] as Dictionary).get(w["type"], {})
	for k in tally:
		(s["block"] as Dictionary)[k] = int((s["block"] as Dictionary).get(k, 0)) + int(tally[k])
	var first := "第 %d 次·第 %d 环 %s %d/%d（%s）" % [int(w["attempt"]) + 1, int(w["ring"]), w["type"], int(w["have"]), int(w["min"]), w["why"]]
	_lines.append("| %s | %s | %d | %d | %s | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s |" % [j["scale"], j["stress"][0], int(j["seed"]), rows.size(), res,
		first, int(w["ring_size"]), w["kind"], _pair(w, "原样"), _pair(w, "只放宽占比"), _pair(w, "只放宽必须型"), _pair(w, "都放宽"),
		_seq(w["rows"]["原样"]["seq_steps"]), _block(w["blockers"]), orig_txt])


func _end() -> void:
	_lines.append("")
	_lines.append("## 合计")
	_lines.append("")
	_lines.append("| 规模·加压 | 根 | 尝试 | 出图 | 卡死 | 全败 | 做了证人 | 证人分类 | 未知（预算耗尽） | 首个受阻那一型的拒因合计 |")
	_lines.append("|---|---|---|---|---|---|---|---|---|---|")
	for k in _sum:
		var s: Dictionary = _sum[k]
		var kinds: Dictionary = s["kinds"]
		var ks: Array = kinds.keys()
		ks.sort()
		var bl: Dictionary = s["block"]
		var bk: Array = bl.keys()
		bk.sort()
		_lines.append("| %s | %d | %d | %d | %d | %d | %d | %s | %d | %s |" % [k, s["roots"], s["attempts"], s["ok"], s["stall"], s["fail"], s["witness"],
			"、".join(ks.map(func(x): return "%s %d" % [x, int(kinds[x])])) if not ks.is_empty() else "—", s["unknown"],
			"、".join(bk.map(func(x): return "%s %d" % [x, int(bl[x])])) if not bk.is_empty() else "—"])
	seed(SEED)
	var rng_ok := randi() == _want
	var uid_ok := ItemInstance._next_uid == _uid0
	var files_ok := _files() == _files0
	_lines.append("")
	_lines.append("隔离：随机流%s、物品编号%s、user:// 顶层文件%s。" % ["没变" if rng_ok else "变了", "没变" if uid_ok else "变了", "没变" if files_ok else "变了"])
	if OS.get_cmdline_user_args().has("--table"):
		print("\n".join(_lines))
	var all_ok := _ok and rng_ok and uid_ok and files_ok
	print("MOD624 %s" % ("OK" if all_ok else "FAIL"))
	finish(0 if all_ok else 1)


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.sort()
	return out
