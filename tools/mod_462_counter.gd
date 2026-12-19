## MOD-462 独立进程对照：在一个全新的进程里按顺序读回同一份存档若干次，每次读完打印宿主的下一个正式编号，再新建一件。
##   godot --headless --path . --script res://tools/mod_462_counter.gd -- --save=存档.json --times=2
## 存档格式：[{kind: "grid" | "stash", data: 容器字典}]（同 Mod462Counter.read）。只认定义 m462_a（隔离物品库）。
## 输出一行 `M462 {...}`：start（进程起点计数）、reads（每次读后的下一号与读回编号）、fresh（最后新建的一件）、model（模型下一号）
extends SceneTree

const C := preload("res://core/run/mod_462/mod462_counter.gd")


func _initialize() -> void:
	var code := _run()
	quit(code)


func _run() -> int:
	var save_path := ""
	var times := 2
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			save_path = a.substr(7)
		elif a.begins_with("--times="):
			times = int(a.substr(8))
	var text := FileAccess.get_file_as_string(save_path)
	var save: Variant = JSON.parse_string(text)
	if not (save is Array):
		printerr("M462 bad save: ", save_path)
		return 2
	var db := ItemDatabase.new()
	var d := ItemDef.new()
	d.id = &"m462_a"
	d.display_name = "m462_a"
	d.shape = ItemShape.from_ascii(["1"])
	db.register(d)
	var start := C.next_uid()
	var model := C.model(start, save, ["m462_a"])
	var reads: Array = []
	for i in times:
		var r := C.read(save, db)
		reads.append({"next": r["next"], "uids": r["uids"]})
	var fresh := ItemInstance.create(d).uid
	print("M462 ", JSON.stringify({"start": start, "model": model["next"], "skipped": model["skipped"].size(), "reads": reads, "fresh": fresh, "next_end": C.next_uid()}))
	return 0
