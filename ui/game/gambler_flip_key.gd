## GAMBLER-04【临场反押】：战斗回放时间轴旁的一句「现在押哪边、净赚多少」加一颗改押键。
## 看过一半（放到、拖到、跳过都算）就锁死，拖回去、重播都不再亮；用过一次也暗下。锁住之前时间轴后半段的刻度不画，免得先看见结局。
class_name GamblerFlipKey
extends VBoxContainer

const T := preload("res://core/run/roles/gambler_table.gd")
const KEY := Vector2(176, 38)

var flow: GameFlow = null
var button: Button

var _view: BattleView
var _offer := {}
var _length := 0.0
var _word: Label


func _init(p_flow: GameFlow, view: BattleView, offer: Dictionary, length: float) -> void:
	flow = p_flow
	_view = view
	_offer = offer.duplicate()
	_length = length
	UiTheme.spacing(self, 0)
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_word = UiTheme.make_label("", 14, UiTheme.INK)
	_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_word)
	button = UiTheme.make_stone_button("", use, false, KEY, 16)
	add_child(button)
	view.advancing.connect(see)
	view.seeked.connect(see)
	view.skipped.connect(see.bind(length))
	see(0.0)


## 看到了 [param t] 秒：到一半先锁
func see(t: float) -> void:
	if not _offer["shut"] and (_length <= 0.0 or t * 2.0 >= _length):
		_offer["shut"] = true
		flow.shut_flip()
	_sync()


func open() -> bool:
	return not _offer["shut"] and not _offer["used"] and int(_offer["to_net"]) >= 1


func use() -> void:
	see(_view.now())
	if not open():
		return
	var why := flow.use_trick(T.Cards.flip.bind(flow.run))
	if why != "":
		button.tooltip_text = UiText.t("bet.trick_failed" if why == "save_failed" else "bet.stale")
		_word.text = button.tooltip_text
		return
	_offer["used"] = true
	_offer["side"] = _offer["to"]
	_offer["net"] = _offer["to_net"]
	_sync()


func _sync() -> void:
	_word.text = UiText.t("bet.flip_now") % [UiText.t("bet.hand_" + String(_offer["side"])), int(_offer["net"])]
	button.disabled = not open()
	button.tooltip_text = "" if button.disabled else UiText.t("bet.flip_tip")
	if _offer["used"]:
		button.text = UiText.t("bet.flip_used")
	elif int(_offer["to_net"]) < 1:
		button.text = UiText.t("bet.flip_small")
	elif _offer["shut"]:
		button.text = UiText.t("bet.flip_shut")
	else:
		button.text = UiText.t("bet.flip_" + String(_offer["to"])) % int(_offer["to_net"])
	_view.timeline().set_gate(_length * 0.5, not _offer["shut"])
