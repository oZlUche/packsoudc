# MOD-77 调用点与接线

| 调用 | 说明 |
|---|---|
| `Mod77Config.from(raw)` | 两键 `loss.breather`（03S3）、`loss.endure`（03P3）；没写 = 开，坏值只停本项，服务不在 = absent |
| `Mod77Settle.fresh(vitality)` | {vit, layers, s3, fights, order} |
| `preset(st, s3)` | 背包预设喘息；有一场开着时拒 `mod77:open` |
| `begin(st, cfg, held, id, kind, cost, tech)` | 开战锁定：booked（预设 + 键开 + 原 breather_why）、endure、layers_in、这一场的持牌；同号回锁定；耐力已尽拒 `mod77:down` |
| `play(st, id, scene, tune)` | 用锁定的持牌与层数真打原场景（P07BrutusLoadFight.play） |
| `settle(st, id, lost)` | 原 loss_of（喘息与不屈取高、正损最低 1）→ 扣耐力 → 硬撑开着才 layers_after；同号回原结果 |
| `round_trip(st)` | 存读 |

正式接线（一线后接）：背包页写 preset；战斗宿主开战调 begin、打完调 settle；不屈科技照原值传 tech；战败保险不经本层。
