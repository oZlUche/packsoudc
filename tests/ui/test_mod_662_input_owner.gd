extends RefCounted

# 输入所有者模型测试：纯逻辑，不依赖游戏场景

const Model = preload("res://core/run/mod_662/input_owner.gd")


# 构造一个标志条目
static func _entry(in_tree: bool, vis: bool, proc: bool, queued: bool, panel_queued: bool) -> Dictionary:
	return {
		"in_tree": in_tree,
		"visible": vis,
		"processing": proc,
		"queued": queued,
		"panel_queued": panel_queued,
	}


static func run_owner(t: TestCase) -> void:
	t.begin("mod_662_input_owner")

	# 空模型
	var m: Model = Model.new()
	t.check(m.top(1, {}) == "", "空栈 top 为空")
	t.check(m.order().is_empty(), "空栈 order 为空")

	# 重复打开：移到顶部且不重复
	t.check(m.attach("a", 1, 1), "附加 a")
	t.check(m.attach("b", 1, 1), "附加 b")
	t.check(m.attach("a", 1, 1), "重复附加 a")
	var o: Array = m.order()
	t.check(o.size() == 2, "无重复")
	t.check(o == ["b", "a"], "重复打开后 a 在顶部")

	# 全部有效时返回顶部
	var ok: Dictionary = _entry(true, true, true, false, false)
	var flags: Dictionary = {"a": ok, "b": ok}
	t.check(m.top(1, flags) == "a", "有效时返回顶部 a")

	# 顶部不在树中回退
	flags = {"a": _entry(false, true, true, false, false), "b": ok}
	t.check(m.top(1, flags) == "b", "不在树中回退到 b")
	# 顶部隐藏回退
	flags = {"a": _entry(true, false, true, false, false), "b": ok}
	t.check(m.top(1, flags) == "b", "隐藏回退到 b")
	# 顶部禁用处理回退
	flags = {"a": _entry(true, true, false, false, false), "b": ok}
	t.check(m.top(1, flags) == "b", "停止处理回退到 b")
	# 拖拽排队释放回退
	flags = {"a": _entry(true, true, true, true, false), "b": ok}
	t.check(m.top(1, flags) == "b", "拖拽排队释放回退到 b")
	# 面板排队释放回退
	flags = {"a": _entry(true, true, true, false, true), "b": ok}
	t.check(m.top(1, flags) == "b", "面板排队释放回退到 b")
	# 两者都排队
	flags = {"a": _entry(true, true, true, true, true), "b": _entry(true, true, true, false, true)}
	t.check(m.top(1, flags) == "", "全部排队时为空")
	# 可见与处理两个标志都关闭
	flags = {"a": _entry(true, false, false, false, false), "b": _entry(true, false, false, false, false)}
	t.check(m.top(1, flags) == "", "可见与处理均关闭时为空")

	# 缺少标志条目 / 非字典 / 非布尔
	t.check(m.top(1, {"b": ok}) == "b", "缺少条目跳过 a")
	t.check(m.top(1, {"a": 5, "b": ok}) == "b", "非字典条目跳过 a")
	t.check(m.top(1, {"a": {"visible": 1}, "b": ok}) == "b", "非布尔标志跳过 a")
	t.check(m.top(1, {"a": {}, "b": ok}) == "a", "空条目使用默认值")
	t.check(m.top(1, {}) == "", "缺失服务全部为空")

	# 分离后回退
	m.detach("a")
	t.check(m.top(1, {"a": ok, "b": ok}) == "b", "分离 a 后回退到 b")
	t.check(not m.order().has("a"), "分离后不在顺序中")
	t.check(m.attach("a", 1, 1), "重新附加 a")

	# 存储标识变化
	t.check(m.top(2, {"a": ok, "b": ok}) == "", "存储变化后为空")
	t.check(not m.attach("c", 1, 2), "存储与地面不同拒绝")
	t.check(not m.attach("c", 0, 0), "非正存储拒绝")
	t.check(not m.attach("", 1, 1), "空标签拒绝")
	t.check(m.order().size() == 2, "拒绝不修改栈")

	# 禁用冻结
	m.enabled = false
	t.check(m.top(1, {"a": ok, "b": ok}) == "", "禁用时 top 为空")
	t.check(not m.attach("c", 1, 1), "禁用时附加失败")
	m.detach("a")
	var frozen: Array = m.order()
	t.check(frozen == ["b", "a"], "禁用时分离无效")

	# 重新启用
	m.enabled = true
	t.check(m.top(1, {"a": ok, "b": ok}) == "a", "重新启用恢复 a")

	# 防御性副本
	var copy: Array = m.order()
	copy.clear()
	copy.append("x")
	var after: Array = m.order()
	t.check(after == ["b", "a"], "修改副本不影响模型")

	# 审计：有效拾取与放下
	var e: Array[String] = m.audit("a", ["a"], ["hand"])
	t.check(e.is_empty(), "有效拾取无错误")
	e = m.audit("a", [&"a"], ["slot"])
	t.check(e.is_empty(), "有效放下无错误")

	# 多个处理者
	e = m.audit("a", ["a", "b"], ["slot"])
	t.check(e.has("multiple_handlers"), "多个处理者")
	t.check(not e.has("wrong_owner"), "多个处理者不报错误所有者")
	# 缺失处理者
	e = m.audit("a", [], ["slot"])
	t.check(e.has("missing_handler"), "缺失处理者")
	e = m.audit("", [], ["slot"])
	t.check(not e.has("missing_handler"), "无期望时不报缺失")
	# 错误所有者
	e = m.audit("a", ["b"], ["slot"])
	t.check(e.has("wrong_owner"), "错误所有者")
	e = m.audit("a", [7], ["slot"])
	t.check(e.has("wrong_owner"), "非字符串处理者")

	# 位置数量为零或二
	e = m.audit("a", ["a"], [])
	t.check(e.has("location_count"), "零个位置")
	e = m.audit("a", ["a"], ["hand", "slot"])
	t.check(e.has("location_count"), "两个位置")
	t.check(e.size() == 1, "仅报位置错误")
