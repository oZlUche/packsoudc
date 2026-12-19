# MOD-443 批量净化对照

生效前清单每项 = [id, 层, 保底, 减益, 系统]（[己方, 对手]）；独立集合每项 = [边, id, 层]；实际事件每项 = [边, id, 移除层, 剩余层, 原因]。

| 样例 | 净化 | 生效前 | 独立应移除 | 实际移除事件 | 剩余 | 对照 |
|---|---|---|---|---|---|---|
| 只清增益 | 己方：全部增益 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"might",3],[0,"haste",1]]` | `[[0,"might",3,0,"removed"],[0,"haste",1,0,"removed"]]` | `[{"bleed_x":5,"fatigue_x":4,"poison_x":2,"rally_x":2},{}]` | 一致 |
| 只清减益 | 己方：全部减益 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"poison_x",2],[0,"bleed_x",5]]` | `[[0,"poison_x",2,0,"removed"],[0,"bleed_x",5,0,"removed"]]` | `[{"fatigue_x":4,"haste":1,"might":3,"rally_x":2},{}]` | 一致 |
| 两项同开 | 己方：全部增益 + 全部减益 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"might",3],[0,"poison_x",2],[0,"haste",1],[0,"bleed_x",5]]` | `[[0,"might",3,0,"removed"],[0,"poison_x",2,0,"removed"],[0,"haste",1,0,"removed"],[0,"bleed_x",5,0,"removed"]]` | `[{"fatigue_x":4,"rally_x":2},{}]` | 一致 |
| 同时填单一 ID 与层数 | 己方：全部减益 + might × 1 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"poison_x",2],[0,"bleed_x",5]]` | `[[0,"poison_x",2,0,"removed"],[0,"bleed_x",5,0,"removed"]]` | `[{"fatigue_x":4,"haste":1,"might":3,"rally_x":2},{}]` | 一致 |
| 单一 ID 拿 2 层 | 己方：bleed_x × 2 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"bleed_x",2]]` | `[[0,"bleed_x",2,3,"removed"]]` | `[{"bleed_x":3,"fatigue_x":4,"haste":1,"might":3,"poison_x":2,"rally_x":2},{}]` | 一致 |
| 单一 ID 层数 0 = 全部 | 己方：bleed_x × 全部 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"bleed_x",5]]` | `[[0,"bleed_x",5,0,"removed"]]` | `[{"fatigue_x":4,"haste":1,"might":3,"poison_x":2,"rally_x":2},{}]` | 一致 |
| 单一 ID 点名系统状态 | 己方：fatigue_x × 全部 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[]` | `[]` | `[{"bleed_x":5,"fatigue_x":4,"haste":1,"might":3,"poison_x":2,"rally_x":2},{}]` | 一致 |
| 两侧同名 · 双方 | 双方：全部减益 | `[[["poison_x",2,0,true,false],["might",1,0,false,false]],[["poison_x",3,0,true,false],["might",2,0,false,false]]]` | `[[0,"poison_x",2],[1,"poison_x",3]]` | `[[0,"poison_x",2,0,"removed"],[1,"poison_x",3,0,"removed"]]` | `[{"might":1},{"might":2}]` | 一致 |
| 两侧同名 · 只清对手 | 对手：全部增益 + 全部减益 | `[[["poison_x",2,0,true,false],["might",1,0,false,false]],[["poison_x",3,0,true,false],["might",2,0,false,false]]]` | `[[1,"poison_x",3],[1,"might",2]]` | `[[1,"poison_x",3,0,"removed"],[1,"might",2,0,"removed"]]` | `[{"might":1,"poison_x":2},{}]` | 一致 |
| 系统状态混排 | 己方：全部增益 + 全部减益 | `[[["fatigue_x",1,0,true,true],["poison_x",1,0,true,false],["rally_x",1,0,false,true],["bleed_x",1,0,true,false],["fatigue2_x",1,0,true,true],["chill_x",1,0,true,false]],[]]` | `[[0,"poison_x",1],[0,"bleed_x",1],[0,"chill_x",1]]` | `[[0,"poison_x",1,0,"removed"],[0,"bleed_x",1,0,"removed"],[0,"chill_x",1,0,"removed"]]` | `[{"fatigue2_x":1,"fatigue_x":1,"rally_x":1},{}]` | 一致 |
| 连续相邻减益 | 己方：全部减益 | `[[["poison_x",1,0,true,false],["bleed_x",2,0,true,false],["chill_x",3,0,true,false],["d4",4,0,true,false],["d5",5,0,true,false]],[]]` | `[[0,"poison_x",1],[0,"bleed_x",2],[0,"chill_x",3],[0,"d4",4],[0,"d5",5]]` | `[[0,"poison_x",1,0,"removed"],[0,"bleed_x",2,0,"removed"],[0,"chill_x",3,0,"removed"],[0,"d4",4,0,"removed"],[0,"d5",5,0,"removed"]]` | `[{},{}]` | 一致 |
| 空集合 · 什么都没有 | 双方：全部增益 + 全部减益 | `[[],[]]` | `[]` | `[]` | `[{},{}]` | 一致 |
| 空集合 · 只有系统状态 | 己方：全部增益 + 全部减益 | `[[["fatigue_x",2,0,true,true],["rally_x",1,0,false,true]],[]]` | `[]` | `[]` | `[{"fatigue_x":2,"rally_x":1},{}]` | 一致 |
| 重复施放 | 己方：全部减益；己方：全部减益 | `[[["might",3,0,false,false],["poison_x",2,0,true,false],["fatigue_x",4,0,true,true],["haste",1,0,false,false],["rally_x",2,0,false,true],["bleed_x",5,0,true,false]],[]]` | `[[0,"poison_x",2],[0,"bleed_x",5]]` | `[[0,"poison_x",2,0,"removed"],[0,"bleed_x",5,0,"removed"]]` | `[{"fatigue_x":4,"haste":1,"might":3,"rally_x":2},{}]` | 一致 |
| 多层带保底 | 己方：全部增益 + 全部减益 | `[[["poison_x",5,2,true,false],["bleed_x",3,3,true,false],["might",4,0,false,false]],[]]` | `[[0,"poison_x",3],[0,"might",4]]` | `[[0,"poison_x",3,2,"removed"],[0,"might",4,0,"removed"]]` | `[{"bleed_x":3,"poison_x":2},{}]` | 一致 |
| 保底与单一 ID | 己方：poison_x × 4 | `[[["poison_x",5,2,true,false]],[]]` | `[[0,"poison_x",3]]` | `[[0,"poison_x",3,2,"removed"]]` | `[{"poison_x":2},{}]` | 一致 |
| 实数据（衰竭 + 中毒 + 血怒 + 流血） | 己方：全部增益 + 全部减益 | `[[["decay",2,0,true,true],["poison",3,0,true,false],["blood_rage",1,0,false,false],["bleed",4,0,true,false]],[]]` | `[[0,"poison",3],[0,"blood_rage",1],[0,"bleed",4]]` | `[[0,"poison",3,0,"removed"],[0,"blood_rage",1,0,"removed"],[0,"bleed",4,0,"removed"]]` | `[{"decay":2},{}]` | 一致 |

## 清除中被触发新加的状态

只清减益 + 「中毒掉光时给自己加 1 层寒冷」：移除 `[[0,"poison_x",2,0,"removed"],[0,"bleed_x",5,0,"removed"]]`（与独立集合一致），剩余 `[{"chill_x":1,"fatigue_x":4,"haste":1,"might":3,"rally_x":2},{}]` —— 寒冷在这一次的集合之外，留下。

隔离核对：随机流 不变 · 物品编号 不变 · user:// 不变 · 对照 一致
