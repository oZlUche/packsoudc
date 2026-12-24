## AREA-01：小型区域的行动钟走完 = 人和东西一起回营地（[constant SideAreaDef.HOME]），不算行动失败。
## 等手上的事了结了才走：最后一步踩上的摊子看完、打完的那一场收完战利品
class_name SideAreaModule
extends RunModule

const ID := &"side_area"


static func of(run: RunState) -> SideAreaModule:
	var m := run.module(ID) as SideAreaModule if run != null else null
	return m if m != null and not m.paused else null


## 这一局的行动钟走完了是回营地（[CountdownModule] 就不判失败）
static func returns_home(run: RunState) -> bool:
	return run != null and SideAreas.is_side(run.chapter) and run.chapter.side_area.clock_returns_home


func id() -> StringName:
	return ID


func install(run: RunState) -> void:
	if run == null:
		return
	_run = run
	if run.stepped.is_connected(_on_stepped):
		return
	run.stepped.connect(_on_stepped)
	run.loot_cleared.connect(try_home)
	run.events.shop_closed.connect(_on_shop_closed)


func _on_stepped(_node_id: int, _reason: StringName) -> void:
	try_home()


func _on_shop_closed(_node: MapNode) -> void:
	try_home()


func try_home() -> void:
	var cd := CountdownModule.of(_run) if _run != null else null
	if paused or cd == null or not cd.has_countdown() or cd.left() > 0 or not StillLoft.idle(_run):
		return
	_run.leave_early(SideAreaDef.HOME)
