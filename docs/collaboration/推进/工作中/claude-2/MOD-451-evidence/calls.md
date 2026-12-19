# MOD-451 调用链（只读）

| 环节 | 位置 | 做什么 |
|---|---|---|
| 事件型出手 | `RuleEngine.evaluate` | 父 = 触发它的那条事件的序号，根 = `root_of(那条)`；`note_root` 把不在元数据里的触发事件记成自己的根 |
| 自主出手 | `RuleEngine._settle` → `_emit_fired` | 根 < 0 时根 = 出手事件自己；出手事件记 `{parent, root, name, kind, uid, side}` |
| 效果因果 | `RuleEngine._apply_effects` → `push_cause / pop_cause` | 效果里 `emit` 的事件记 `{parent = 出手, root}`；嵌套出手压栈、弹栈后外层继续用自己的出手当父 |
| 受伤前 | `BattleContext` 受伤前派发（同步） | 序号照发，但不写元数据；规则听到时 `note_root` 记成父 −1、根是自己 |
| 还原 | `BattleContext.parent_chain / root_of` | 沿 `parent` 往上走，缺元数据的那格名字为空、父当 −1 停；`root_of` 读记下的根，没记 = 自己 |
| 回复 | `CombatantRuntime` 的资源变化 → `resource_changed`（原因 regen） | 不在任何出手里，不写元数据 |
| 本卡 | `core/run/mod_451/` `Mod451AncestryCheck` | 按载荷认主（伤害 uid、记号状态、回复原因），独立走父链，与 parent_chain / root_of 对照；副本上删元数据测缺项；追踪开关两场比 |
