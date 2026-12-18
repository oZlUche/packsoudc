# MOD-73 调用点与接线

| 调用 | 说明 |
|---|---|
| `Mod73LoadView.view(p, cfg)` | 真演练的隔离副本（`P07BrutusLoadPractice.restore(p.to_dict())`），持牌去掉 MOD-20 关着的牌；真演练不动 |
| `held(p, cfg)` | 有效持牌（只读） |
| `look(p, id, cfg, opts)` | 副本上跑原 look（原 bill），关着那项的请求先去掉，回执 off 写原因 |
| `step_to(p, id, cfg, opts)` | 副本上跑原 step_to（扣费、存次、进战斗点的盾记录都按有效视图），只把 record 与地图（位置、时间）交回真演练；持牌槽不动 |
| `asks / wait / shield` | 同 MOD-20 语义，读有效视图 |
| `slots(p)` | 真持牌槽与存档持牌的观察值 |

替换点：原 `Mod20Move._with`（core/run/mod_20/mod20_move.gd:22）在调用时换 `p.picks`。正式宿主（一线后接）把移动入口改调 Mod73LoadView.look / step_to 即可；Mod20Config 各键不变，不新建总开关。
