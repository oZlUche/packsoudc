extends RefCounted

# 总开关：关闭时一律返回中性结果
var enabled: bool = true

# 命中：整包且非勾选模式时优先有效的包，否则先物品后包
func hit(item: int, bag: int, whole: bool, pick: bool) -> int:
	if not enabled or item < -1 or bag < -1:
		return -1
	if whole and not pick and bag >= 0:
		return bag
	if item >= 0:
		return item
	return bag if bag >= 0 else -1

# 中性结果：无信号、焦点不变、无框选动作
func _out(sig: String = "", uid: int = -1, focus: int = -2, box_action: String = "") -> Dictionary:
	return {"signal_name": sig, "uid": uid if sig != "" else -1, "focus": focus, "box_action": box_action}

# 点击：对照 InventoryView._gui_input 的纯逻辑版本
func click(item: int, bag: int, ctrl: bool, pick: bool, right: bool, dbl: bool, pressed: bool, box: bool, shift: bool, boxing: bool) -> Dictionary:
	if not enabled or item < -1 or bag < -1:
		return _out()
	# 框选中：左键松开 = 框完
	if boxing and not right and not pressed:
		return _out("", -1, -2, "release")
	# 框选中：右键按下 = 撤掉框
	if boxing and right and pressed:
		return _out("", -1, -2, "cancel")
	if not pressed:
		return _out()
	var uid: int = hit(item, bag, ctrl, pick)
	# 按住 Shift 从包的空处起拖也是框选
	if box and not right and not dbl and shift and item == -1 and bag >= 0:
		return _out("", -1, -2, "start")
	var focus: int = -2
	var action: String = ""
	if uid == -1:
		if not right:
			focus = -1     # 点空处：收起焦点
			if box and not dbl:
				action = "start"     # 从空格起拖 = 框选
		return _out("", -1, focus, action)
	if right:
		return _out("menu", uid)     # 右键 = 上下文菜单
	if pick:
		return _out("" if dbl else "pick", uid)     # 双击第二下不算勾选
	if dbl:
		return _out("double", uid)     # 双击 = 快速置入
	return _out("grab", uid, uid)     # 单击 = 设焦点并抓取
