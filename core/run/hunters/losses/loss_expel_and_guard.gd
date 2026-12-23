## 输了玩家被赶回上一个点，猎手驻守原地（此后不动）
class_name LossExpelAndGuard
extends HunterLossOutcome


func apply(h: Hunter, sys: HunterSystem) -> void:
	sys.expel_player()
	h.guarding = sys.may_guard(h.node_id)     # RIDGE-HUNTER-01：单向图上不守死唯一的上山路（守不了就照常走动）


func describe() -> String:
	return UiText.t("hunter.loss_expel_guard")
