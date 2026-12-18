## MOD-127：原猎手系统的同形外壳。状态、规则、随机数全是 [HunterSystem] 原样；只把每次「玩家走完一步」交给 [Mod127Step] 先过闸：
## 同一个实际移动序号来第二次 = 重复通知，不再移动、不再生成；暂停时不动、不开打（恢复后也不补追暂停期间的步数）。
## 宿主的两处调用（RunState 进点闸门、原地耗时的 waited）都是动态调 run.hunters.on_player_step，换成本壳即全部经过闸门。
class_name Mod127Hunters
extends HunterSystem

var gate: RefCounted = null
var _in_step := false


## 用原系统的存档复制一份外壳（同一局、同一套定义；原对象不再使用）
static func adopt(p_run: RunState, p_gate: RefCounted) -> Mod127Hunters:
	if p_run == null or p_run.hunters == null:
		return null
	var old := p_run.hunters
	if old is Mod127Hunters:
		(old as Mod127Hunters).gate = p_gate
		return old
	var sys := Mod127Hunters.new()
	sys.setup(p_run, old.config, old.defs)
	sys.restore(old.to_dict())
	sys.last_loss_id = old.last_loss_id
	sys.last_fought = old.last_fought
	sys.gate = p_gate
	p_run.hunters = sys
	return sys


func on_player_step() -> void:
	if gate == null:
		super.on_player_step()
		return
	if not gate.call(&"begin"):
		return
	_in_step = true
	super.on_player_step()
	_in_step = false
	gate.call(&"finish")


func check_engagement() -> bool:
	if gate != null and not _in_step and not bool(gate.call(&"live")):
		return false
	var hit := super.check_engagement()
	if hit and gate != null and not _in_step:
		gate.call(&"note_poke")
	return hit
