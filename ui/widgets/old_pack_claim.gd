## P06-2A：基地「仓库」页包架下面的【领取旧背包】（[method GameFlow.claim_old_pack]）。
## P06 试验开关关着、这档领过、已经有一只时整块不露；远征没结束、带回来的还没收、别处占着等领不了的时候键压灰、下面写原因（资格保留）。
## 点键只发 [signal claim_asked]，确认页与领取由 [MetaScreen] 做（取消不发）
class_name OldPackClaim
extends VBoxContainer

signal claim_asked

const SIZE := Vector2(228, 48)
const FONT := 16
const WHY_FONT := 14

var flow: GameFlow = null
var key: Button = null
var why_label: Label = null


func setup(p_flow: GameFlow) -> OldPackClaim:
	flow = p_flow
	name = "OldPackClaim"
	key = UiTheme.make_stone_button(UiText.t("old_pack.claim"), func(): claim_asked.emit(), false, SIZE, FONT)
	key.name = "ClaimKey"
	add_child(key)
	why_label = UiTheme.make_wrapped("", WHY_FONT, UiPalette.FG, SIZE.x)
	why_label.name = "ClaimWhy"
	add_child(why_label)
	flow.meta.changed.connect(refresh)
	flow.meta.rack.changed.connect(refresh)
	refresh()
	return self


## 按现在的局外状态摆：露不露、能不能按、原因
func refresh() -> void:
	if flow == null or flow.meta == null:
		visible = false
		return
	var why := flow.old_pack_why()
	visible = why == "" or P06BagAccess.SHOWN_WHY.has(why)
	key.disabled = why != ""
	why_label.text = reason_text(why)
	why_label.visible = why_label.text != ""


static func reason_text(why: String) -> String:
	return "" if why == "" or not P06BagAccess.SHOWN_WHY.has(why) else UiText.t("old_pack.why_" + why)
