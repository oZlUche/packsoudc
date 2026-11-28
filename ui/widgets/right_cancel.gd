## 409（作者 2026-11-28「按推荐」）：右键取消 —— 左键开了个头、还没落定的事，右键 = 当这一下没发生。
##
## 两件公用的事放这里：
## - 第 1 条：左键按着一颗按钮还没松（按钮都是松开才算），右键 = 这一下不算。导演在 `_input` 里统一接（[method cancel_held]），不改每颗按钮。
## - 第 2 条：两步确认「再点一次」等第二下的时候，在那颗键上右键 = 立刻回弹（[method bind]）。
## 拖着道具、框选、地图、滑条、浮窗、HUD 拖动各自在自己的输入里接（它们按着左键时独占鼠标，右键也先到它们那里）。
class_name RightCancel
extends RefCounted


## 第 2 条：在 [param c] 上右键时调 [param cancel]（`func() -> bool`，真的取消了返回 true，这一下就被吃掉）
static func bind(c: Control, cancel: Callable) -> void:
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT and cancel.call():
			c.accept_event())


## 第 1 条：从左键按下时鼠标下那个控件往上找接这一下的按钮（中间隔着拦鼠标的控件就算没有）
static func button_of(hovered: Control) -> BaseButton:
	var c := hovered
	while c != null:
		if c is BaseButton:
			return c as BaseButton
		if c.mouse_filter == Control.MOUSE_FILTER_STOP:
			return null
		c = c.get_parent() as Control
	return null


## 第 1 条：让 [param b] 这次按下作废 —— 松开时不再发 pressed。按下就生效的按钮（`ACTION_MODE_BUTTON_PRESS`）早已生效，不管。返回作没作废
static func cancel_press(b: BaseButton) -> bool:
	if b == null or b.disabled or b.action_mode == BaseButton.ACTION_MODE_BUTTON_PRESS or (b.button_mask & MOUSE_BUTTON_MASK_LEFT) == 0:
		return false
	b.disabled = true     # 禁用会清掉按钮「正在按」的状态，马上放开
	b.disabled = false
	return true
