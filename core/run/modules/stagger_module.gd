## STAGGER-01：这一局错峰装填能调到几级（出发时照科技定下，进度跟存档走 `modules.stagger`）。规则在 [Stagger]
class_name StaggerModule
extends RunModule

const ID := &"stagger"

var level := 1


static func level_of(run: RunState) -> int:
	var m := run.module(ID) as StaggerModule if run != null else null
	return m.level if Stagger.enabled and m != null and not m.paused else 0


static func wanted(run: RunState) -> bool:
	return run.modules_saved.has(String(ID)) or not run.module_input(ID).is_empty()


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run != null and not run.modules_saved.has(String(ID)):
		level = clampi(int(run.module_input(ID).get("level", 1)), 1, Stagger.MAX_LEVEL)


func to_dict() -> Dictionary:
	return {"level": level}


func restore(d: Dictionary) -> void:
	level = clampi(int(d.get("level", 1)), 1, Stagger.MAX_LEVEL)
