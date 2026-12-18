## MOD-173：动作事实与提示对照表（真开局、真合成、真入库；隔离临时档）。
##
##     godot --headless --path . --script res://tools/mod_173_coach_action.gd -- --out out.md
extends CliTool

const T := preload("res://tests/run/test_mod_173_coach_action.gd")
const GF := preload("res://tests/run/test_game_flow.gd")
const S := preload("res://tests/run/flow_support.gd")
const K := preload("res://core/run/mod_173/mod173_keys.gd")
const D := preload("res://core/run/mod_173/mod173_desk.gd")


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := table()
	var at := args.find("--out")
	if at >= 0 and at + 1 < args.size():
		var f := FileAccess.open(args[at + 1], FileAccess.WRITE)
		f.store_string(out)
		f.close()
	print(out)
	finish()


static func table() -> String:
	var c := GF._content()
	var lines: Array[String] = ["| 提示 | 步骤 | 实物 | 合成事实 | 入库事实 | 重复到达 | 提示次数 | coach_done |", "|---|---|---|---|---|---|---|---|"]
	for on in [true, false]:
		var got := T._ready(c, "tool")
		var f: GameFlow = got[0]
		var desk := D.make(f, {K.KEY: on})
		desk.bind()
		var heard := T._heard(f)
		var crafting := CraftingModule.of(f.run)
		var row := func(step: String, thing: String) -> void:
			lines.append("| %s | %s | %s | %d | %d | %d | %d | %s |" % ["开" if on else "关", step, thing, desk.facts.count(GameFlow.ACTION_FUSE),
				desk.facts.count(GameFlow.ACTION_STORE), desk.facts.dup_count(GameFlow.ACTION_FUSE) + desk.facts.dup_count(GameFlow.ACTION_STORE),
				heard.size(), ",".join(f.meta.coach_done)])
		var bad := crafting.fuse((got[1] as ItemInstance).uid, (got[2] as ItemInstance).uid, &"mod173_other")
		row.call("失败合成", "ok=%s" % bad["ok"])
		var d := crafting.fuse((got[1] as ItemInstance).uid, (got[2] as ItemInstance).uid)
		row.call("合成", "ok=%s %s" % [d["ok"], d.get("output", "")])
		crafting.done.emit(d)
		row.call("同一通知再到", "—")
		var p := T._pair(f.run)
		var d2 := crafting.fuse((p[0] as ItemInstance).uid, (p[1] as ItemInstance).uid)
		row.call("再合一次", "ok=%s" % d2["ok"])
		var e := desk.store_all()
		row.call("空入库", "moved=%d" % int(e["moved"]))
		T._board_with(f, ["bandage"])
		var s := desk.store_all()
		row.call("入库", "moved=%d" % int(s["moved"]))
		desk.note(GameFlow.ACTION_STORE, String(s["fact_key"]))
		row.call("同一通知再到", "—")
		desk.unbind()
		S.cleanup(T.PREFIX + "tool")
	return "\n".join(lines) + "\n"
