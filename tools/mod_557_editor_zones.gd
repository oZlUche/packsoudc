## MOD-557 编辑器跨区改边后的门点同步（只读：每次新 build 一份图交给编辑器改，不写文件，不改生成器）：
##     godot --headless --path . --script res://tools/mod_557_editor_zones.gd -- --table
## 退出 0 = 实际编辑器每一步（含撤回、删点）写进图里的成员与口都等于独立重建、区规矩三条提示都等于自己算的，
## 且本进程的随机流、物品编号、user:// 顶层文件不变。
extends CliTool

const W := preload("res://core/run/mod_557/mod557_editor_walk.gd")
const SCENE := "res://ui/map_editor/map_editor.tscn"
const MAPS := 4

static var all_ok := true

var _ed: Node = null


var _files0: Array = []
var _want := 0
var _uid0 := 0


## 编辑器要进了场景树才搭界面（_ready），所以放到第一帧再做
func run() -> void:
	_files0 = _files()
	seed(20265570)
	_want = randi()
	_uid0 = ItemInstance._next_uid
	_ed = load(SCENE).instantiate()
	root.add_child(_ed)


func tick(_delta: float) -> bool:
	if _done:
		return true
	if not _ed.is_node_ready():
		return false
	seed(20265570)
	print(table(_ed))
	var same_rand := randi() == _want
	var same_uid := ItemInstance._next_uid == _uid0
	var same_files := _files() == _files0
	print("\n隔离核对：随机流 %s · 物品编号 %s · user:// %s · 对照 %s" % ["不变" if same_rand else "有变",
		"不变" if same_uid else "有变", "不变" if same_files else "有变", "一致" if all_ok else "不一致"])
	_ed.queue_free()
	finish(0 if same_rand and same_uid and same_files and all_ok else 1)
	return true


static func _files() -> Array:
	var out: Array = []
	var d := DirAccess.open("user://")
	if d == null:
		return out
	for f in d.get_files():
		out.append([f, FileAccess.get_modified_time("user://" + f)])
	out.append(d.get_directories())
	return out


static func _cfg() -> RingMapConfig:
	return (load("res://data/chapters/free_mode.tres") as ChapterDef).map_source.generator_config


static func _zones(m: Dictionary, key: String) -> String:
	var parts: PackedStringArray = []
	for z in m:
		parts.append("%d：%s" % [int(z), str(m[z][key])])
	return "；".join(parts) if not parts.is_empty() else "—"


static func _gates(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for z in r.mirror:
		var info: Dictionary = r.mirror[z]
		var s := "%d：%s" % [int(z), str(info.gates)]
		if not (info.portal_gates as Array).is_empty():
			s += "（传送 %s）" % str(info.portal_gates)
		parts.append(s)
	return "；".join(parts) if not parts.is_empty() else "—"


static func _danger(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for z in r.mirror:
		var info: Dictionary = r.mirror[z]
		parts.append("%d：%d%s" % [int(z), int(info.first_danger), "（混）" if bool(info.mixed) else ""])
	return "；".join(parts) if not parts.is_empty() else "—"


static func _moves(r: Dictionary) -> String:
	var parts: PackedStringArray = []
	for z in r.moves:
		var mv: Dictionary = r.moves[z]
		parts.append("%d：%s → %s" % [int(z), str(mv.gone), str(mv.new)])
	return "；".join(parts) if not parts.is_empty() else "—"


static func _hints(list: Array) -> String:
	return "<br>".join(PackedStringArray(list)) if not list.is_empty() else "—"


static func _line(r: Dictionary) -> String:
	return "| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [r.case, r.act, _zones(r.mirror, "members"), _gates(r),
		"是" if bool(r.same_table) else "**否**", _danger(r), str(r.own_rules) + ("（按最高危险还该有 %s）" % str(r.muted) if not (r.muted as Array).is_empty() else ""), "是" if bool(r.same_rules) else "**否**",
		_moves(r), _hints(r.added), _hints(r.removed)]


static func table(ed: Node) -> String:
	var lines: PackedStringArray = ["# MOD-557 编辑器跨区改边后的门点同步", ""]
	lines.append("每一步都是实际编辑器的公开动作（移除边、连边开关、传送模式连边、改区、删点）。动作之后从节点区号和现有道路独立重建成员与口（口 = 区内一头连着区外的点，传送单列），比编辑器写进图里的区表；危险档 = 编号最小成员的危险（区规矩只看它，「混」= 成员危险不一）；区提示只比区规矩那三条（规模、口数、连通），键「规则:区号」。图是自由模式真实配置按生成器重试法 build 的新副本。")
	lines.append("")
	var head := "| 情形 | 动作 | 成员（独立重建） | 口（独立重建） | 区表相同 | 危险档 | 该有的区提示 | 提示相同 | 口的迁移（没了 → 新出） | 提示新增 | 提示消失 |"
	var rule := "|---|---|---|---|---|---|---|---|---|---|---|"
	var pick := W.pick_map(_cfg(), 1, 10)
	if pick.is_empty():
		all_ok = false
		lines.append("找不到合适的图")
		return "\n".join(lines)
	var res := W.walk(ed, pick.graph, int(pick.zone))
	lines.append("## 正向（种子 %d，区 %d）" % [int(pick.seed), int(pick.zone)])
	lines.append("")
	lines.append(head)
	lines.append(rule)
	for r in res.rows:
		lines.append(_line(r))
		all_ok = all_ok and bool(r.same_table) and bool(r.same_rules)
	lines.append("")
	lines.append("## 撤回（按相反顺序做等价动作：改回原区号；拆了的路按原种类再连，传送切传送模式并填回原代价；连上的再点一次）")
	lines.append("")
	lines.append(head)
	lines.append(rule)
	for r in res.back:
		lines.append(_line(r))
		all_ok = all_ok and bool(r.same_table) and bool(r.same_rules)
	var left: Dictionary = res.left
	lines.append("")
	lines.append("撤回后与载图时比：点 %s；少的路 %s；多的路 %s；区表 %s；边表先后 %s。" % [
		str(left.nodes) if not (left.nodes as Array).is_empty() else "无差", str(left.edges_gone) if not (left.edges_gone as Array).is_empty() else "无",
		str(left.edges_new) if not (left.edges_new as Array).is_empty() else "无", str(left.zones) if not (left.zones as Array).is_empty() else "无差",
		"变了（重连的路排到末尾）" if bool(left.order) else "不变"])
	var d := W.walk_delete(ed, W.build_like_generate(_cfg(), int(pick.seed)), int(pick.zone))
	lines.append("")
	lines.append("## 删点（同图新副本；编辑器加点只给新编号，没有等价撤回）")
	lines.append("")
	lines.append(head)
	lines.append(rule)
	for r in d.rows:
		lines.append(_line(r))
		all_ok = all_ok and bool(r.same_table) and bool(r.same_rules)
	# 换几张图把同一套动作再跑一遍，只计数
	var counts := {"maps": 0, "steps": 0, "table_bad": 0, "rules_bad": 0, "portal_gap": 0, "silenced": 0, "muted": 0, "left_only_order": 0}
	var s0 := int(pick.seed) + 1
	while int(counts.maps) < MAPS and s0 < 60:
		var p := W.pick_map(_cfg(), s0, 60 - s0)
		if p.is_empty():
			break
		s0 = int(p.seed) + 1
		var rr := W.walk(ed, p.graph, int(p.zone))
		counts.maps += 1
		for r in rr.rows + rr.back:
			counts.steps += 1
			counts.table_bad += 0 if bool(r.same_table) else 1
			counts.rules_bad += 0 if bool(r.same_rules) else 1
			counts.portal_gap += 1 if not (r.portal_gap as Array).is_empty() else 0
			counts.silenced += 1 if not (r.silenced as Array).is_empty() else 0
			counts.muted += 1 if not (r.muted as Array).is_empty() else 0
		var lf: Dictionary = rr.left
		if (lf.nodes as Array).is_empty() and (lf.edges_gone as Array).is_empty() and (lf.edges_new as Array).is_empty() and (lf.zones as Array).is_empty():
			counts.left_only_order += 1
	all_ok = all_ok and int(counts.table_bad) == 0 and int(counts.rules_bad) == 0
	lines.append("")
	lines.append("## 另 %d 张图（种子 %d 之后符合条件的）同一套动作" % [int(counts.maps), int(pick.seed)])
	lines.append("")
	lines.append("| 步数（含撤回） | 区表不同 | 提示不同 | 区表口数 不等于 提示数的口数（传送口） | 危险档混、整片区提示静音（括号里：按最高危险会多出提示） | 撤回后只差边表先后 |")
	lines.append("|---:|---:|---:|---:|---:|---:|")
	lines.append("| %d | %d | %d | %d | %d（%d） | %d / %d |" % [int(counts.steps), int(counts.table_bad), int(counts.rules_bad),
		int(counts.portal_gap), int(counts.silenced), int(counts.muted), int(counts.left_only_order), int(counts.maps)])
	return "\n".join(lines)
