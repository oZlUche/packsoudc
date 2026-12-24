## TROPHY-01 打赢首领以后问的一屏（[method GameFlow.offer_trophy]）：左边是地上那件大件、搬着它有什么麻烦，右边是背包。
## 拖进背包才能「搬着走」；没拿就「直接离开」。拿起、放回同 [CartScreen]
class_name TrophyScreen
extends CartScreen

const TEXT := {
	"take": {"zh": "搬着走", "en": "Haul it out"},
	"take_tip": {"zh": "走到一个还开着的撤离点才算带走", "en": "Reach an open extraction point to bring it home"},
	"leave": {"zh": "直接离开", "en": "Leave now"},
	"leave_tip": {"zh": "大件留在这儿，带着身上的东西撤离", "en": "Leave it here and extract with everything you carry"},
	"road": {"zh": "搬着它不能从这儿离开，得走到撤离点。猎手会知道你在哪，倒计时多给 %d 步。", "en": "You can't leave from here with it. Walk to an extraction point. Hunters will know where you are. You get %d extra steps on the countdown."},
	"down": {"zh": "上来的路都能往下走了。", "en": " You can now walk back down the paths you climbed."},
	"pay_first": {"zh": "带回去：%d 金，在陈列室占一块地方", "en": "Bring it home: %d Gold and a place in the Gallery"},
	"pay": {"zh": "带回去：%d 金", "en": "Bring it home: %d Gold"},
	"why": {"zh": "这里只放「%s」", "en": "Only \"%s\" goes here"},
}

var _leave: Button = null


static func tx(key: String) -> String:
	return UiText.pick(TEXT[key])


func _module() -> TrophyModule:
	return TrophyModule.of(flow.run)


func _def() -> ItemDef:
	return flow.items.get_def(_module().trophy)


func _title() -> String:
	return Names.of(_def())


func _push_text() -> String:
	return tx("take")


func _put_key() -> String:
	return "act.put_down"


func _back_key() -> Button:
	_push.tooltip_text = tx("take_tip")
	_leave = ScrollKey.make(tx("leave"), leave)
	_leave.name = "Leave"
	_leave.tooltip_text = tx("leave_tip")
	return _leave


func _add_notes(left: Container) -> void:
	var trouble := _wrapped(TrophyModule.trouble_of(_module().trophy), 18, UiPalette.FG, 340)
	trouble.name = "Trouble"
	left.add_child(trouble)
	if _module().stage == TrophyModule.OFFERED:
		left.add_child(_wrapped(tx("road") % TrophyModule.CLOCK + (tx("down") if _climbed() else ""), 16, UiPalette.FG, 340))
	var first := Trophies.count(flow.meta, _module().trophy) == 0
	left.add_child(_wrapped(tx("pay_first" if first else "pay") % (Trophies.FIRST if first else Trophies.AGAIN), 16, UiPalette.GOOD, 340))


func _climbed() -> bool:
	return HunterSystem.has_one_way_roads(flow.run.map)


## HINT-01
func first_things() -> Array:
	return [[CodexMet.TROPHY, FirstMetNote.rect_of.bind(_view)]] if _module().stage == TrophyModule.OFFERED else []


#region 公开动作
func push() -> bool:
	return flow.haul_trophy()


func leave() -> bool:
	return flow.leave_trophy()


func to_map() -> bool:
	return flow.hide_overlay()


func escape() -> bool:
	return to_map()
#endregion


func _why(key: String, _inst: ItemInstance) -> String:
	return tx("why") % Names.of(_def()) if key != "" else ""


func _refresh() -> void:
	var held := _module().held() != null
	_push.disabled = not held
	if _leave != null:
		_leave.disabled = held
