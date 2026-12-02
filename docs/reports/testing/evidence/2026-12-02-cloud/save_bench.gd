## 用独立 XDG_DATA_HOME 运行。每个样本预热 5 次，再测 100 次完整游戏存读路径。
extends CliTool
const Prologue := preload("res://tests/run/test_prologue.gd")
const Records := preload("res://tests/ui/test_run_records_261.gd")

func run() -> void:
	var c := Prologue._content()
	var rules := GameFlow.load_meta_rules()
	var techs := GameFlow.load_techs()
	var state := Prologue._start(c, 7)
	var meta := MetaState.new(rules)
	var path := "user://qa_io.json"
	for sample in ["new_meta", "history20", "prologue"]:
		if sample == "history20":
			for i in 20:
				Records._run(meta, i + 1)
		for i in 105:
			var start := Time.get_ticks_usec()
			var err := RunSave.write(state, path) if sample == "prologue" else MetaSave.write(meta, path)
			var written := Time.get_ticks_usec()
			var ok: bool
			var done: int
			if sample == "prologue":
				var loaded := RunSave.read(c.items, c.enemies, c.sets, path)
				done = Time.get_ticks_usec()
				ok = loaded != null and loaded.travel.current_id == state.travel.current_id and loaded.chapter.id == state.chapter.id
				if loaded != null:
					loaded.dispose()
			else:
				var loaded := MetaSave.read(c.items, path, rules, techs)
				done = Time.get_ticks_usec()
				ok = loaded != null and loaded.history.size() == meta.history.size() and loaded.funds == meta.funds
			if err != OK or not ok:
				finish(1)
				return
			if i >= 5:
				print("IO,%s,%d,%d,%d,%d" % [sample, i - 4, FileAccess.get_file_as_bytes(path).size(), written - start, done - written])
		AtomicFile.remove(path)
	# 与读取存档页一致：三行依次调用 summary，计时不含控件布局。
	var slots := SaveSlots.new("user://qa_io_slots")
	for n in range(1, 4):
		slots.ensure_dir(n)
		if MetaSave.write(meta, slots.meta_path(n)) != OK:
			finish(1)
			return
	for i in 105:
		var start := Time.get_ticks_usec()
		for n in range(1, 4):
			if int(slots.summary(n, c.items, rules)["runs"]) != 20:
				finish(1)
				return
		if i >= 5:
			print("LIST,%d,%d" % [i - 4, Time.get_ticks_usec() - start])
	for n in range(1, 4):
		slots.remove(n)
	state.dispose()
	finish(0)
