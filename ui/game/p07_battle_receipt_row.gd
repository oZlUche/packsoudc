class_name P07BattleReceiptRow
extends Control
## P07-L1-15 A2：搜刮页玩家棋盘下（战果页「继续」右边）独占的一行 —— 金币图 + 余额（钱包现值，常驻），
## 认得这一页的那一笔时再写「本战 +N　已入账」（还没入账写「结算中」）。第一次展示轻亮一次（[method P07BattleReceipt.light]，读回不重亮）。
## 只读：不发钱、不改账；离开这一页记「已离开」由 [GameFlow] 管（换屏那一下），这里不碰。

## 这一行的高（设计像素，排版给它单独留出来）
const H := 36.0
const FONT := 18
## 轻亮：从金色淡回原色要几秒
const LIGHT_SEC := 0.8

var run: RunState = null
## 这一页认的那一笔（空 = 只见余额）
var receipt_id := ""
var _text: RichTextLabel = null
## 字底下那块便条（局内不写裸字）
var _plate: PanelContainer = null
var _shown := ""


static func make(p_run: RunState, p_id: String) -> P07BattleReceiptRow:
	var r := P07BattleReceiptRow.new()
	r.name = "BattleReceipt"
	r.run = p_run
	r.receipt_id = p_id
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.custom_minimum_size = Vector2(0.0, H)
	r._text = UiTheme.rich_line("", FONT, UiTheme.INK)
	r._text.name = "Text"
	r._text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r._plate = PanelContainer.new()
	r._plate.theme_type_variation = UiTheme.PANEL_HUD_WELL
	UiTheme.apply_tone(r._plate, UiTheme.PANEL_HUD_WELL)
	r._plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r._plate.add_child(r._text)
	r.add_child(r._plate)
	r.refresh()
	return r


## 这一行现在写什么（bbcode 前的原文：金币记号 + 数）
func line() -> String:
	if run == null:
		return ""
	var parts: Array[String] = [SaveReport.COIN + str(run.wallet.balance if run.wallet != null else 0)]
	var v := P07BattleReceipt.view(run, receipt_id) if receipt_id != "" else {}
	if not v.is_empty() and String(v["id"]) == receipt_id:
		if String(v["state"]) == P07BattleReceipt.SETTLING:
			parts.append(P07BattleReceipt.tx("settling"))
		elif bool(v["gain"]):
			parts.append(P07BattleReceipt.tx("gain") % str(int(v["got"])))
			parts.append(P07BattleReceipt.tx("paid"))
	return "　".join(parts)


## 余额随交易变：每帧比一次，变了才换字
func refresh() -> void:
	var now := line()
	if now == _shown:
		return
	_shown = now
	_text.text = now.replace(SaveReport.COIN, UiTheme.tip_icon("coin", "", UiTheme.sz(FONT)))
	_place()


func text() -> String:
	return _shown


## 第一次展示：亮一次（之后、读回都不亮）。返回亮没亮
func light_once() -> bool:
	if receipt_id == "" or not P07BattleReceipt.light(run, receipt_id):
		return false
	modulate = UiTheme.STONE_GOLD.lightened(0.3)
	var tw := create_tween()
	tw.tween_property(self, "modulate", Color.WHITE, LIGHT_SEC)
	return true


## 进了树才亮（第一次展示的那一页）
func _ready() -> void:
	light_once()


func _process(_delta: float) -> void:
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_place()


## 字竖着居中、靠左
func _place() -> void:
	if _text == null:
		return
	_plate.reset_size()
	var sz := _plate.get_combined_minimum_size()
	_plate.position = Vector2(0.0, floorf((size.y - sz.y) * 0.5))
