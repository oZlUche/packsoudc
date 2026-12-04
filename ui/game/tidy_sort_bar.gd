## 430（作者 2026-12-04）：仓库「整理」旁的三枚排法键 —— 类型 / 大小 / 稀有度（[constant GridTidy.SORT_KIND] 等）。
## 三枚一组、按下的那枚就是当前排法；点另一枚 = 换排法并马上整理一遍（[signal chosen]），选择记进存档。
## 键的样子由调用方给（基地石刻键 / 结算木牌 / 开局木牌），这里只管成组与按下态
class_name TidySortBar
extends BoxContainer

signal chosen(mode: int)

const KEYS: Array[String] = ["wh.sort_kind", "wh.sort_size", "wh.sort_rarity"]

var _buttons: Array[Button] = []


## [param make]：func(text: String, handler: Callable) -> Button；[param current]：当前排法；[param upright]：竖着排（开局屏那行横着放不下）
static func build(make: Callable, current: int, gap: int = 4, upright: bool = false) -> TidySortBar:
	var bar := TidySortBar.new()
	bar.name = "TidySortBar"
	bar.vertical = upright
	bar.add_theme_constant_override("separation", gap)
	var group := ButtonGroup.new()
	for i in KEYS.size():
		var b: Button = make.call(UiText.t(KEYS[i]), bar._pick.bind(i))
		b.name = "Sort%d" % i
		b.toggle_mode = true
		b.button_group = group
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_child(b)
		bar._buttons.append(b)
	bar.show_mode(current)
	return bar


## 把按下态摆到 [param mode] 上（不发信号）
func show_mode(mode: int) -> void:
	for i in _buttons.size():
		_buttons[i].set_pressed_no_signal(i == mode)


## 现在按下的是哪一种
func mode() -> int:
	for i in _buttons.size():
		if _buttons[i].button_pressed:
			return i
	return GridTidy.SORT_KIND


## 点一枚（测试也直接调）
func pick(i: int) -> void:
	show_mode(i)
	chosen.emit(i)


func _pick(i: int) -> void:
	pick(i)


func set_disabled(off: bool) -> void:
	for b in _buttons:
		b.disabled = off
