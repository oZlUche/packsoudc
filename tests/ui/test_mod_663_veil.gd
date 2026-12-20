extends RefCounted

const Model = preload("res://core/run/mod_663/fuse_veil.gd")

const A: int = 1
const B: int = 2
const OTHER: int = 7


# 中性快照
static func _neutral() -> Dictionary:
	return {
		"opened": false,
		"veil": -1,
		"board_mark": -1,
		"ground_mark": -1,
		"quiet": -1,
	}


# 打开后期望快照
static func _expected_open(sb: bool, tb: bool, gh: bool) -> Dictionary:
	return {
		"opened": true,
		"veil": A if gh and sb else -1,
		"board_mark": B if tb else -1,
		"ground_mark": B if not tb else -1,
		"quiet": B,
	}


# 取消后期望快照：遮罩与标记清除，仅保留对 b 的静默
static func _expected_cancelled() -> Dictionary:
	return {
		"opened": false,
		"veil": -1,
		"board_mark": -1,
		"ground_mark": -1,
		"quiet": B,
	}


static func run_veil(t: TestCase) -> void:
	t.begin("MOD-663 融合遮罩模型")

	for i: int in 8:
		var sb: bool = (i & 1) != 0
		var tb: bool = (i & 2) != 0
		var gh: bool = (i & 4) != 0
		var tag: String = "[组合 source_board=%s target_board=%s ghost=%s]" % [sb, tb, gh]
		var m: Model = Model.new()

		# 打开前快照为中性
		t.check(m.snapshot() == _neutral(), tag + " 打开前快照应为中性")

		# 拒绝非法参数
		t.check(not m.open(-1, B, sb, tb, gh), tag + " a 为负数应被拒绝")
		t.check(not m.open(A, -1, sb, tb, gh), tag + " b 为负数应被拒绝")
		t.check(not m.open(A, A, sb, tb, gh), tag + " a 与 b 相同应被拒绝")
		t.check(m.snapshot() == _neutral(), tag + " 非法打开后快照仍为中性")

		# 正常打开
		t.check(m.open(A, B, sb, tb, gh), tag + " 合法参数应打开成功")
		var opened: Dictionary = _expected_open(sb, tb, gh)
		t.check(m.snapshot() == opened, tag + " 打开后快照应完全匹配")

		# 拒绝重入
		t.check(not m.open(4, 5, not sb, not tb, not gh), tag + " 已打开时重入应被拒绝")
		t.check(m.snapshot() == opened, tag + " 重入失败后快照不变")

		# 打开期间悬停全部被抑制
		t.check(m.hover(A), tag + " 打开时悬停 a 应被抑制")
		t.check(m.hover(B), tag + " 打开时悬停 b 应被抑制")
		t.check(m.hover(OTHER), tag + " 打开时悬停其他 uid 应被抑制")
		t.check(m.snapshot() == opened, tag + " 打开期间悬停不改变快照")

		# 取消：清除遮罩与标记，保留静默
		m.cancel()
		t.check(m.snapshot() == _expected_cancelled(), tag + " 取消后应清除遮罩与标记并保留 b 的静默")
		t.check(m.hover(B), tag + " 取消后悬停 b 仍被抑制")

		# 负数悬停不解除静默
		t.check(not m.hover(-1), tag + " 负数悬停不应被抑制")
		t.check(not m.hover(-99), tag + " 其他负数悬停不应被抑制")
		t.check(m.snapshot()["quiet"] == B, tag + " 负数悬停不应解除静默")
		t.check(m.hover(B), tag + " 负数悬停后 b 仍被抑制")

		# 同名但不同 uid 的物品解除静默，之后返回 b 允许悬停
		t.check(not m.hover(OTHER), tag + " 悬停不同 uid 不应被抑制")
		t.check(m.snapshot() == _neutral(), tag + " 悬停不同 uid 后静默应解除")
		t.check(not m.hover(B), tag + " 解除后返回 b 应允许悬停")

		# 取消后可再次打开
		t.check(m.open(A, B, sb, tb, gh), tag + " 取消后应能再次打开")
		t.check(m.snapshot() == opened, tag + " 再次打开快照应完全匹配")

		# 重置
		m.reset()
		t.check(m.snapshot() == _neutral(), tag + " 重置后快照应为中性")
		t.check(not m.hover(B), tag + " 重置后悬停 b 不应被抑制")
		t.check(m.open(A, B, sb, tb, gh), tag + " 重置后应能重新打开")

		# 禁用：冻结打开/取消/悬停
		m.enabled = false
		t.check(m.snapshot() == _neutral(), tag + " 禁用时快照应为中性")
		t.check(not m.open(4, 5, sb, tb, gh), tag + " 禁用时打开应失败")
		m.cancel()
		t.check(not m.hover(A), tag + " 禁用时悬停不应被抑制")
		t.check(not m.hover(OTHER), tag + " 禁用时悬停其他 uid 不应被抑制")
		m.enabled = true
		t.check(m.snapshot() == opened, tag + " 重新启用后打开状态应被冻结保留")

		# 禁用时悬停不解除静默
		m.cancel()
		m.enabled = false
		t.check(not m.hover(OTHER), tag + " 禁用时悬停返回假")
		m.enabled = true
		t.check(m.snapshot() == _expected_cancelled(), tag + " 禁用时悬停不应解除静默")

		# 禁用时重置仍无条件生效
		m.enabled = false
		m.reset()
		m.enabled = true
		t.check(m.snapshot() == _neutral(), tag + " 禁用时重置应无条件清空")

		# 禁用后打开前的取消也冻结
		m.enabled = false
		t.check(not m.open(A, B, sb, tb, gh), tag + " 禁用时从空状态打开应失败")
		m.enabled = true
		t.check(m.snapshot() == _neutral(), tag + " 禁用期间失败的打开不应留下状态")

		# 返回字典相互独立
		t.check(m.open(A, B, sb, tb, gh), tag + " 独立性检查前打开成功")
		var s1: Dictionary = m.snapshot()
		var s2: Dictionary = m.snapshot()
		t.check(not is_same(s1, s2), tag + " 每次快照应返回新字典")
		s1["opened"] = false
		s1["veil"] = 99
		s1["board_mark"] = 99
		s1["ground_mark"] = 99
		s1["quiet"] = 99
		s1["extra"] = true
		t.check(s2 == opened, tag + " 修改一个快照不影响另一个")
		t.check(m.snapshot() == opened, tag + " 修改返回字典不影响模型")
