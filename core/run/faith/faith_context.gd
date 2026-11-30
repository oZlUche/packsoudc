## 信仰重构 A（交接方案 §2.3）：一次查询的信仰快照 —— 选的、有效的、联系状态、经验值。
## UI、事件条件、神坛、预估读同一份（[method RunState.faith_context]）；编译器只拿其中的有效信仰（[member CompileInput.faith]）
class_name FaithContext
extends RefCounted

## 玩家选的神 id（空 = 不奉神）
var selected: StringName = &""
## 有效的神 id（= 选的；作者 2026-11-30 删了信物，选了就有效）
var effective: StringName = &""
## [constant FaithState.NONE] / [constant FaithState.OK]
var connection: StringName = FaithState.NONE
## 选的那位神攒了多少经验值
var points: int = 0
