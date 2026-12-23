class_name PendulumPhase
extends RefCounted

## 钟摆相位：每 4 秒在正向/反向窗口间交替
## 默认正向 [0,4)：每次合格攻击 flat -= cut；反向 [4,8)：仅首个合格攻击 flat += 6（之后被格挡也算已消耗）
## 校时台把本场奇偶窗口互换：开场反摆 [0,4)，4 秒后转正摆

const WINDOW_SECONDS: int = 4
const REVERSE_BONUS: int = 6
const CUT_MIN: int = 2
const CUT_MAX: int = 4


## 按进度等级返回减伤值，越界返回 0
static func reduction(level: int) -> int:
	if level >= 0 and level <= 3:
		return 2
	if level >= 4 and level <= 8:
		return 3
	if level >= 9 and level <= 12:
		return 4
	return 0


## 返回加到 packet.flat 上的有符号变化量；只修改 flat 与 victim.pendulum_window
## 在免疫之后、固定减伤与格挡之前调用；不发事件，钳制由调用方处理
@warning_ignore("integer_division")
static func apply(now: int, packet: DamagePacket, pure: bool) -> int:
	if packet == null:
		return 0
	# 负时间跳过
	if now < 0:
		return 0

	var victim: CombatantRuntime = packet.victim
	if victim == null or victim.dead:
		return 0

	# 仅 2..4 视为启用
	var cut: int = victim.pendulum_cut
	if cut < CUT_MIN or cut > CUT_MAX:
		return 0

	# 合格性：敌对攻击、正原始伤害、非纯粹、未取消、未反转
	if not _eligible(packet, victim, pure):
		return 0

	var period: int = WINDOW_SECONDS * StatMath.ONE

	# 整数窗口索引：默认偶数为正向、奇数为反向；校时后整组互换
	@warning_ignore("integer_division")
	var window: int = now / period
	var reverse_window: bool = (window % 2 == 1) != victim.pendulum_reverse
	var delta: int = 0

	if not reverse_window:
		# 正向窗口：每次合格攻击都减
		delta = -cut
	else:
		# 反向窗口：每个窗口仅首次生效；空窗口不会累积
		if victim.pendulum_window == window:
			return 0
		victim.pendulum_window = window
		delta = REVERSE_BONUS

	delta *= StatMath.ONE
	packet.flat += delta
	return delta


## 合格性检查
static func _eligible(packet: DamagePacket, victim: CombatantRuntime, pure: bool) -> bool:
	if pure or packet.pure:
		return false
	if packet.cancelled or packet.inverted:
		return false
	if not packet.is_attack():
		return false
	if packet.raw <= 0:
		return false
	# 来源阵营须为 0 或 1 且与受害者不同
	var side: int = packet.source_side
	if side != 0 and side != 1:
		return false
	if side == victim.side:
		return false
	# 技能定义标记为纯粹则排除
	if packet.def().pure:
		return false
	return true
