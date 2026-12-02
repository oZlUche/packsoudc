## 用独立测试槽重现原子替换的两次改名之间被中断。只在本次新建的目录里测试。
extends CliTool

func run() -> void:
	var prefix := "user://qa_interrupted_%d" % Time.get_ticks_usec()
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(prefix)):
		finish(2)
		return
	var slots := SaveSlots.new(prefix)
	var items := ItemDatabase.new()
	items.load_dir()
	slots.ensure_dir(1)
	var path := slots.meta_path(1)
	var meta := MetaState.new()
	meta.funds = 731
	if MetaSave.write(meta, path) != OK:
		finish(2)
		return
	print("control_valid_main first_empty=",slots.first_empty()," summary_exists=",slots.summary(1,items)["exists"])
	meta.funds = 732
	if not store_text(AtomicFile.tmp_path(path), MetaSave.to_text(meta)) or DirAccess.rename_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".prev")) != OK:
		finish(2)
		return
	var recovered := MetaSave.read(items, path)
	var flow := GameFlow.new(items)
	flow.slots = slots
	flow.use_slot(2)
	print("before readable_funds=", recovered.funds if recovered else -1, " summary=", slots.summary(1, items), " load_slot=", flow.load_slot(1), " first_empty=", slots.first_empty())
	var started := flow.start_new_game()
	var after := MetaSave.read(items, path)
	print("new_game=", started, " selected_slot=", flow.slot, " after_funds=", after.funds if after else -1, " prev_exists=", FileAccess.file_exists(path + ".prev"), " tmp_exists=", FileAccess.file_exists(path + ".tmp"))
	finish(0)
