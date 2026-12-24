## BOSS-STAY-01 打赢首领以后问的一屏（[method GameFlow.offer_boss_leave]）：撤离，还是暂不撤离、之后走回来再撤。
## 还能接着走下一张图的，这两颗键在 [LinkScreen] 上
class_name BossLeaveScreen
extends GameScreen

const TEXT := {
	"title": {"zh": "撤离？", "en": "Extract?"},
	"go": {"zh": "撤离", "en": "Extract"},
	"go_tip": {"zh": "带着身上的东西离开", "en": "Leave with everything you carry"},
}


func open(_payload: Dictionary) -> void:
	var page := _centered_panel(Vector2(360, 0), 24)
	_frame_title(UiText.pick(TEXT["title"]))
	var keys := _hbox(16)
	keys.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(keys)
	var go := ScrollKey.primary(UiText.pick(TEXT["go"]), leave)
	go.name = "Go"
	go.tooltip_text = UiText.pick(TEXT["go_tip"])
	keys.add_child(go)
	var later := ScrollKey.make(LinkScreen.tx("stay"), stay)
	later.name = "Stay"
	later.tooltip_text = LinkScreen.tx("stay_tip")
	keys.add_child(later)


func leave() -> bool:
	return flow.leave_after_boss()


func stay() -> bool:
	return flow.stay_after_boss()


## 选了才走，按 Esc 收不起来
func escape() -> bool:
	return false
