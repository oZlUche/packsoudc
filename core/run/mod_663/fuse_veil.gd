extends RefCounted

# 融合遮罩模型：对应 inventory_panel._hold_fusion 与 _quiet_check

# 启用开关：禁用时冻结编辑，快照为中性
var enabled: bool = true

var _opened: bool = false
var _a: int = -1
var _b: int = -1
var _source_board: bool = false
var _target_board: bool = false
var _ghost: bool = false
var _quiet: int = -1


# 打开融合：拒绝负数、相同 uid 与重入
func open(a: int, b: int, source_board: bool, target_board: bool, ghost: bool) -> bool:
	if not enabled or _opened:
		return false
	if a < 0 or b < 0 or a == b:
		return false
	_opened = true
	_a = a
	_b = b
	_source_board = source_board
	_target_board = target_board
	_ghost = ghost
	_quiet = b
	return true


# 取消：清除遮罩与标记，但保留对 b 的静默
func cancel() -> void:
	if not enabled or not _opened:
		return
	_opened = false
	_a = -1
	_b = -1
	_source_board = false
	_target_board = false
	_ghost = false


# 悬停：返回是否被抑制
func hover(uid: int) -> bool:
	if not enabled:
		return false
	if _opened:
		return true
	if _quiet < 0 or uid < 0:
		# 负数悬停永不解除静默
		return false
	if uid == _quiet:
		return true
	# 悬停到其他有效 uid 后解除静默
	_quiet = -1
	return false


# 快照：每次返回新字典
func snapshot() -> Dictionary:
	var live: bool = enabled and _opened
	return {
		"opened": live,
		"veil": _a if live and _ghost and _source_board else -1,
		"board_mark": _b if live and _target_board else -1,
		"ground_mark": _b if live and not _target_board else -1,
		"quiet": _quiet if enabled else -1,
	}


# 重置全部状态（保留启用开关）
func reset() -> void:
	_opened = false
	_a = -1
	_b = -1
	_source_board = false
	_target_board = false
	_ghost = false
	_quiet = -1
