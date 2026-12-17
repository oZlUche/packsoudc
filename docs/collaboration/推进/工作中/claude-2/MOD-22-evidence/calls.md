# MOD-22 调用表

门控 `Mod22AppraiserGate` 都是静态函数，第一个参数是 L2-12 演练服务 `P07AppraiserCheckPractice`，第二个是 `Mod22AppraiserKeys.resolve(cfg, dev)` 的结果。门控不复制规则，只在原服务前判断先后。

| 调用 | 先后 | 关键时的结果 | 原服务是否被调用 |
|---|---|---|---|
| `check_look(p, res, uid, slots, s4)` | 原服务照看 → 无待选且预查关时改写 why/cost | `why = mod22:check_off`，`cost = 0` | 只读 |
| `check(p, res, uid, slots, s4)` | 待选 → 预查键 → 原服务 | `mod22:check_off`，不扣次、不写记录、不记动作 | 否 |
| `appraise_look(p, res, uid, slot, opts)` | 原服务照看 → 无待选且鉴定关时改写 why/n | `why = mod22:appraise_off`，`n = 0` | 只读 |
| `appraise(p, res, uid, slot, opts)` | 待选 → 鉴定键 → 原服务 | `mod22:appraise_off`，不抽、不占本趟一次 | 否 |
| `appraise_take(p, res, k)` | 直接原服务 | 不受键影响：原件、原槽、原顺序收尾一次；非法序号 `pick`；第二次 `not_shown` | 是 |
| `appraise_other(p, res, uid, slot)` | 08S3 拒后待看且鉴定关 → 拒；否则原服务 | `mod22:appraise_off`（另看一件是新的抽取） | 否 |
| `appraise_end(p, res)` | 直接原服务 | 关上已开的拒绝 | 是 |
| `request(p, kind, args)` | 记下当时动作数与章节 | — | 只读 |
| `submit(p, res, req)` | 种类 → 动作数/章节 → 对应门控 | `mod22:kind` / `mod22:stale` | 视种类 |
| `facts(p)` | 剩余预查、预查记录、鉴定记录、动作数、各件 rolls/proc/hist/on | — | 只读 |

换装、卸下、加工、布局、换章、开打不经门控，照原服务走（测试里核对过关键后都照常）。
