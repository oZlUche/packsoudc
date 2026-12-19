## MOD-571 证据：猎手在地图标记与悬停文字间的可见性。自由模式 A3 真实通用局，7 个情形 × 种子；
## 每行 = 一帧：猎手（定义@点、离玩家几步、本卡判 / 宿主判、是否注入）、视图标记、本卡复算、悬停点与浮窗里的猎手名字次数。
## 用法：godot --headless --path . --script res://tools/mod_571_hunter_map_presence.gd -- --out <文件> [--seeds 7,11]
extends SceneTree

const X := preload("res://core/run/mod_571/mod571_presence.gd")
const T := preload("res://tests/ui/test_mod_571_hunter_map_presence.gd")

var out_path := ""
var seeds: Array = [7, 11]


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	for i in args.size():
		if args[i] == "--out" and i + 1 < args.size():
			out_path = args[i + 1]
		if args[i] == "--seeds" and i + 1 < args.size():
			seeds = Array(args[i + 1].split(",")).map(func(x: String) -> int: return int(x))
	_go.call_deferred()


func _go() -> void:
	UiTheme.install()
	root.size = Vector2i(1600, 1600)
	var md: Array[String] = []
	md.append("# MOD-571 猎手标记与悬停文字（工具 tools/mod_571_hunter_map_presence.gd 生成）")
	md.append("")
	md.append("环境：%s，%s，显示 %s。章节 free_mode，难度 ascension_3（带 hunter_1 追猎者）；角色取第一个；开局叠层看完、取第一个入口、收掉开局选牌。" % [Engine.get_version_info()["string"], OS.get_name(), DisplayServer.get_name()])
	md.append("帧由工具手动推（地图视图 _process 1/60 s）。「同帧」= 动作刚返回；「下一帧」= 再推一帧。「新浮窗」= 悬停之后没再动过；动过没重新悬停、窗还开着的是「旧字」，窗已收的记「已收」，钉住的单列。浮窗名字分「行」（_hunter_tip 那一行，红字名字）与「预览」（行动预览「可能够得着」那一行，名字去重，只许看得见的）。")
	md.append("注入的猎手 uid 从 900 起，cooldown 99（不自己走）；隐藏样例 = 照抄 hunter_1、可见方式改 HIDDEN、名字不改。")
	md.append("")
	md.append("## 汇总")
	md.append("")
	md.append("| 种子 | 情形 | 样例 | 行数 | 标记不符 | 新浮窗不符 | 旧字行 | 已收行 | 钉住行 | 外泄 | 残留 | 有看得见的帧 | 感知次数 / 日志点名看不见的 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	var detail: Array[String] = []
	for sd: int in seeds:
		for n in X.scenes():
			var r := X.run_scene(String(n), T.make_game(root), sd)
			var s := X.summary(r)
			md.append("| %d | %s | %s | %d | %s | %s | %d | %d | %d | %s | %s | %s | %d / %d |" % [sd, n, r.get("kind", "—"), s["rows"], _list(s["mark_bad"]), _list(s["tip_bad"]),
				(s["old_text"] as Array).size(), (s["closed"] as Array).size(), (s["pinned"] as Array).size(), _list(s["leaks"]), _list(s["stale"]), "是" if s["seen_any"] else "否",
				(r.get("sensed", []) as Array).size(), s["sensed_named_hidden"]])
			detail.append("")
			detail.append("### 种子 %d · %s（%s）" % [sd, n, r.get("kind", "—")])
			detail.append("")
			detail.append("| 帧 | 行 | 玩家 | 猎手（定义@点 d 本卡/宿主） | 视图标记 | 本卡复算 | 悬停 | 浮窗状态 | 浮窗里的名字 | 该写 | 一致 | 残留 |")
			detail.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
			for x: Dictionary in r["rows"]:
				detail.append(_row(x))
			var sensed: Array = r.get("sensed", [])
			if not sensed.is_empty():
				detail.append("")
				detail.append("感知（sensed 信号）：" + "；".join(sensed.map(func(e: Dictionary) -> String:
					return "帧 %d uid %d 本卡判%s，日志「%s」" % [e["f"], e["uid"], "看得见" if e["seen"] else "看不见", String(e["line"]).strip_edges()])))
			Support.cleanup("m571_" + String(n))
	md.append_array(detail)
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	print("\n".join(md))
	quit(0)


const Support := preload("res://tests/run/flow_support.gd")


static func _list(a: Array) -> String:
	return "—" if a.is_empty() else "；".join(a)


static func _names(tip: String) -> String:
	var out: Array = []
	for n in ["追猎者", "守路人"]:
		var c := X.name_counts(tip, n)
		if int(c[0]) + int(c[1]) > 0:
			out.append("%s 行×%d%s" % [n, c[0], " 预览×%d" % c[1] if int(c[1]) > 0 else ""])
	return "，".join(out) if not out.is_empty() else "—"


static func _row(x: Dictionary) -> String:
	var hs: Array = (x["hunters"] as Array).map(func(h: Dictionary) -> String:
		return "%s%s@%d d%d %s/%s%s" % [h["def"], "" if h["alive"] else "（死）", h["node"], int(h["d"]), "见" if h["mine"] else "否", "见" if h["host"] else "否", " 注" if h["injected"] else ""])
	var st := "钉住" if x["pinned"] else ("新" if x["fresh"] else ("旧字" if String(x["tip"]) != "" else "已收"))
	if int(x["hover"]) < 0:
		st = "—"
	var tw: Dictionary = x["tip_want"]
	var want := "，".join(tw.keys().map(func(k: String) -> String: return "%s×%d" % [k, tw[k]])) if not tw.is_empty() else "—"
	return "| %d | %s | %d | %s | %s | %s | %s | %s | %s | %s | %s | %s |" % [x["f"], x["tag"], x["at"], "；".join(hs) if not hs.is_empty() else "—",
		_list(x["marks"]), _list(x["want"]), "—" if int(x["hover"]) < 0 else str(x["hover"]), st, _names(String(x["tip"])), want,
		("标记✓" if x["marks_ok"] else "标记✗") + (" 浮窗✓" if x["tip_ok"] else " 浮窗✗"), _list(x["stale"])]
