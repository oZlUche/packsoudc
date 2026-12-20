extends RefCounted

# 输入所有者参考实现：用于地面路由的独立校验，不调用宿主，不使用随机数。

# 是否启用；禁用时冻结所有编辑，top 返回空字符串
var enabled: bool = true

# 标签栈（末尾为顶部）
var _stack: Array[String] = []
# 标签到存储标识的映射
var _storage: Dictionary = {}


# 附加标签：标签非空，存储标识为正且与 ground 相同；重复标签移到顶部且不重复
func attach(label: String, storage: int, ground: int) -> bool:
	if not enabled:
		return false
	if label.is_empty():
		return false
	if storage <= 0 or storage != ground:
		return false
	var idx: int = _stack.find(label)
	if idx >= 0:
		_stack.remove_at(idx)
	_stack.append(label)
	_storage[label] = storage
	return true


# 移除标签
func detach(label: String) -> void:
	if not enabled:
		return
	var idx: int = _stack.find(label)
	if idx >= 0:
		_stack.remove_at(idx)
	_storage.erase(label)


# 读取布尔标志；缺省使用默认值，类型非法时返回 null 表示无效
func _flag(entry: Dictionary, key: String, def: bool) -> Variant:
	if not entry.has(key):
		return def
	var v: Variant = entry[key]
	if typeof(v) != TYPE_BOOL:
		return null
	return v


# 反向扫描，返回当前存储匹配且标志有效的最上层标签
func top(ground: int, flags: Dictionary) -> String:
	if not enabled:
		return ""
	var i: int = _stack.size() - 1
	while i >= 0:
		var label: String = _stack[i]
		i -= 1
		var st: int = int(_storage.get(label, 0))
		if st <= 0 or st != ground:
			continue
		# 缺少标志条目的标签不可用
		if not flags.has(label):
			continue
		var raw: Variant = flags[label]
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var entry: Dictionary = raw
		var in_tree: Variant = _flag(entry, "in_tree", true)
		var vis: Variant = _flag(entry, "visible", true)
		var proc: Variant = _flag(entry, "processing", true)
		var queued: Variant = _flag(entry, "queued", false)
		var panel_queued: Variant = _flag(entry, "panel_queued", false)
		if in_tree == null or vis == null or proc == null or queued == null or panel_queued == null:
			continue
		# 参考实现额外要求面板未排队释放
		if bool(in_tree) and bool(vis) and bool(proc) and not bool(queued) and not bool(panel_queued):
			return label
	return ""


# 审计：多个处理者、错误所有者、缺失处理者、物理位置数量不为一（含拖拽）
func audit(expected: String, handlers: Array, locations: Array) -> Array[String]:
	var errors: Array[String] = []
	if handlers.size() > 1:
		errors.append("multiple_handlers")
	if handlers.size() == 1:
		var h: Variant = handlers[0]
		if typeof(h) != TYPE_STRING and typeof(h) != TYPE_STRING_NAME:
			errors.append("wrong_owner")
		elif String(h) != expected:
			errors.append("wrong_owner")
	if handlers.is_empty() and not expected.is_empty():
		errors.append("missing_handler")
	if locations.size() != 1:
		errors.append("location_count")
	return errors


# 返回栈顺序的防御性副本
func order() -> Array:
	var out: Array = []
	for l: String in _stack:
		out.append(l)
	return out
