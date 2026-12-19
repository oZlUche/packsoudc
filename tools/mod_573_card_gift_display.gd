## MOD-573 证据：选牌赠物弹窗与地面实收。真实游戏屏（自由模式、标准出装、自然之神），每个情形 × 种子；
## 表 1 = 手动推帧（测试同一套）：每件一行（信号帧、当时在哪、弹窗出现几次、最终去向）；
## 表 2 = 真实帧：不手推，等引擎走一帧，看延后的弹窗是不是同一帧画出、行是不是三件都在。
## 用法：godot --headless --path . --script res://tools/mod_573_card_gift_display.gd -- --out <文件> [--seeds 7,11]
extends SceneTree

const X := preload("res://core/run/mod_573/mod573_gifts.gd")
const T := preload("res://tests/ui/test_mod_573_card_gift_display.gd")
const Support := preload("res://tests/run/flow_support.gd")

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
	root.size = Vector2i(1600, 1200)
	var mk := T.make_game(root)
	var md: Array[String] = []
	md.append("# MOD-573 选牌赠物弹窗（工具 tools/mod_573_card_gift_display.gd 生成）")
	md.append("")
	md.append("环境：%s，%s，显示 %s。章节 free_mode（教学关掉），出装 standard，起手信仰 nature，玩家生命 10000。" % [Engine.get_version_info()["string"], OS.get_name(), DisplayServer.get_name()])
	md.append("来源分开记：自然出现（升一级选牌里本来就有）、替换候选牌（测试把第一张换成目标牌）、宿主结算（构造战报给收获）、宿主发放直调（NatureGifts.give）、注入（只发信号，不放东西）。")
	md.append("")
	var nat := X.find_natural(mk, range(1, 25))
	Support.cleanup("m573_find")
	md.append("自然出现的种子：%s；选牌里出现但这局能给的东西是空的牌：%s" % [str(nat.get("seed", "无")) + " " + String(nat.get("card", "")), str(nat.get("empty_pool", {}))])
	md.append("")
	md.append("## 汇总（手动推帧）")
	md.append("")
	md.append("| 种子 | 情形 | 来源 | 信号 | 弹窗 | 行与队列不符 | 漏显示 | 重复显示 | 漏发 | 只显示未发 | 无声发放 | 被换掉的窗 |")
	md.append("|---|---|---|---|---|---|---|---|---|---|---|---|")
	var detail: Array[String] = []
	for sd: int in seeds:
		for n in X.scenes():
			var r := X.run_scene(String(n), mk, sd, nat)
			var v := X.verdict(r)
			md.append("| %d | %s | %s | %d | %d | %s | %s | %s | %s | %s | %s | %s |" % [r["seed"], n, r.get("kind", "—"), (r.get("gifts", []) as Array).size(), (r.get("popups", []) as Array).size(),
				_list(v["bad_rows"]), _list(v["missing_show"]), _list(v["twice"]), _list(v["missing_give"]), _list(v["shown_not_given"]), _list(v["silent"]),
				_list((v["replaced"] as Array).map(func(x: Dictionary) -> String: return "帧 %d：%s → %s" % [x["f"], str(x["old"]), str(x["new"])]))])
			detail.append("")
			detail.append("### 种子 %d · %s（%s）" % [r["seed"], n, r.get("kind", "—")])
			detail.append("")
			detail.append("步骤：" + "；".join((r.get("steps", []) as Array).map(func(s: Array) -> String: return "%s → %s" % [s[0], str(s[1])])))
			detail.append("")
			detail.append("| uid | 道具 | 信号帧 | 信号说地上 | 当时在 | 入队后队列长 | 排了画窗 | 注入 | 局 | 最终在 |")
			detail.append("|---|---|---|---|---|---|---|---|---|---|")
			for g: Dictionary in r.get("gifts", []):
				detail.append("| %d | %s（%s） | %d | %s | %s | %d | %s | %s | %d | %s |" % [g["uid"], g["name"], g["def"], g["f"], _yn(g["says_ground"]), g["at"], g["queue"],
					_yn(g["scheduled"]), _yn(g["injected"]), g["run"], r["final_at"].get(int(g["uid"]), "—")])
			detail.append("")
			detail.append("| 帧 | 时点 | 队列 | 窗开着 | 窗里的行 | 地面 | 背包 |")
			detail.append("|---|---|---|---|---|---|---|")
			for x: Dictionary in r.get("frames", []):
				detail.append("| %d | %s | %d | %s | %s | %d | %d |" % [x["f"], x["tag"], x["queue"], _yn(x["popup"]), _list(x["rows"]), x["ground"], x["bag"]])
			Support.cleanup("m573_" + String(n))
	md.append_array(detail)
	md.append("")
	md.append("## 真实帧（不手推，等引擎）")
	md.append("")
	md.append("| 种子 | 情形 | 时点 | 队列 | 窗开着 | 窗里的行 |")
	md.append("|---|---|---|---|---|---|")
	for sd: int in seeds:
		for row in await _real(mk, sd):
			md.append("| %d | %s |" % [sd, row])
	if out_path != "":
		var fa := FileAccess.open(out_path, FileAccess.WRITE)
		fa.store_string("\n".join(md) + "\n")
		fa.close()
	print("\n".join(md))
	quit(0)


## 单件与同帧三件，各走真实帧：动作刚返回 / 一帧后 / 关窗一帧后
func _real(mk: Callable, sd: int) -> Array:
	var rows: Array = []
	for n in ["single_replace", "same_frame"]:
		var p := X.open(mk, "m573_real_" + n, sd)
		p.level_up()
		if n == "single_replace":
			p.pick(X.CARDS[0], true)
		else:
			p.pick(X.HARVEST, true)
			await process_frame
			p.harvest(3)
		rows.append(_snap(p, n, "动作刚返回"))
		await process_frame
		rows.append(_snap(p, n, "一帧后"))
		p.map.call("close_gifts")
		await process_frame
		rows.append(_snap(p, n, "关窗一帧后"))
		p.close()
		await process_frame
		Support.cleanup("m573_real_" + n)
	return rows


static func _snap(p: Mod573Gifts, n: String, tag: String) -> String:
	var s := p.sample(tag)
	return "%s | %s | %d | %s | %s" % [n, tag, s["queue"], _yn(s["popup"]), _list(s["rows"])]


static func _yn(b: Variant) -> String:
	return "是" if bool(b) else "否"


static func _list(a: Array) -> String:
	return "—" if a.is_empty() else "；".join(a.map(func(x: Variant) -> String: return str(x)))
