## 477：不开界面，直接跑一个环节，打印每一屏发生了什么。
##
##     godot --headless --path . --script res://tools/trial.gd -- --kind=event --id=event_clock_vendor --coins=50 --pick=0,1
##     godot --headless --path . --script res://tools/trial.gd -- --kind=battle --id=raider --items=shortsword,knife --runs=20
##     godot --headless --path . --script res://tools/trial.gd -- --list=events      （events / enemies / chapters / characters / loadouts）
##
## 能写的键见 [constant NodeTrial.DEFAULTS]，另有：
##   --pick=0,1    事件依次选第几项（从 0 数）
##   --runs=20     种子从 --seed 起连跑这么多次，最后给一行汇总
##   --reload      站到点上之后先读一次档再走，用来看存档续玩
##   --json        一次一行 JSON，给脚本用
## 退出码：0 = 跑完；1 = 写错了或走不下去。
extends CliTool

const PREFIX := "user://node_trial"
const LISTS := ["events", "enemies", "chapters", "characters", "loadouts"]


func run() -> void:
	var opts: Dictionary = split_args(OS.get_cmdline_user_args())["opts"]
	var f := NodeTrial.new_flow(PREFIX)
	var code := _go(f, opts)
	NodeTrial.leave(f)
	NodeTrial.remove_saves(f)
	finish(code)


func _go(f: GameFlow, opts: Dictionary) -> int:
	if opts.has("list"):
		return _list(f, String(opts["list"]))
	var picks: Array[int] = []
	for p in String(opts.get("pick", "")).split(",", false):
		picks.append(int(p))
	var runs := maxi(1, int(opts.get("runs", 1)))
	var spec := {}
	for key in opts:
		if key not in ["pick", "runs", "reload", "json"]:
			spec[key] = opts[key]
	if spec.has("hunters"):
		spec["hunters"] = String(spec["hunters"]) == "true"
	var first := int(spec.get("seed", 1))
	var hunters := f.hunter_defs
	var tally := {}
	var stuck := 0
	for i in runs:
		spec["seed"] = first + i
		f.hunter_defs = hunters
		f.meta = GameFlow.new_meta(f.meta_rules)
		var why := NodeTrial.enter(f, spec)
		if why == "" and opts.has("reload") and not f.continue_run():
			why = "读档接不上"
		if why != "":
			print("跑不了：" + why)
			return 1
		var rows := NodeTrial.play(f, picks)
		if opts.has("json"):
			print(JSON.stringify({"seed": first + i, "steps": rows}))
		else:
			print("种子 %d" % (first + i))
		for row in rows:
			if not opts.has("json"):
				print("  " + _line(row))
			if row.has("stuck"):
				stuck += 1
			if row["screen"] in ["战斗", "结算"]:
				var key := "%s %s" % [row["screen"], ("赢" if row["won"] else "输") if row.has("won") else row["outcome"]]
				tally[key] = int(tally.get(key, 0)) + 1
	if runs > 1:
		print("合计 %d 次：%s" % [runs, tally])
	return 1 if stuck > 0 else 0


func _list(f: GameFlow, what: String) -> int:
	var rows := {
		"events": f.event_defs.values(), "enemies": f.enemies.enemy_ids().map(func(id: StringName) -> EnemyDef: return f.enemies.enemy(id)),
		"chapters": f.chapters, "characters": f.characters, "loadouts": f.loadouts}
	if not LISTS.has(what):
		print("只能列 " + " / ".join(LISTS))
		return 1
	for def in rows[what]:
		print("%s　%s" % [def.id, Names.of(def) if what != "events" else def.title])
	return 0


static func _line(row: Dictionary) -> String:
	match row["screen"]:
		"事件":
			var parts: Array[String] = []
			for i in row["options"].size():
				var o: Dictionary = row["options"][i]
				parts.append("%s%d %s%s" % ["→" if i == row["picked"] else "", i, o["label"], "" if o["locked"] == "" else "（选不了：%s）" % o["locked"]])
			return "事件 %s　%s" % [row["id"], "　".join(parts)]
		"商店":
			var goods: Array = row["goods"]
			return "商店　" + "　".join(goods.map(func(g: Dictionary) -> String: return "%s %d" % [g["id"], g["price"]]))
		"战斗":
			return "战斗　%s，%.1f 秒" % ["赢" if row["won"] else "输", row["seconds"]]
	var rest := row.duplicate()
	rest.erase("screen")
	return "%s　%s" % [row["screen"], JSON.stringify(rest) if not rest.is_empty() else ""]
