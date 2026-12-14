# 未付款背包撤单、托付战败与分批交货

2026-12-14 · [未解决区](../../collaboration/qa/未解决区/README.md) · main `e0289aff94ea12913b11b9e53f0b6c1b72daf9c0` 与 #1316 `59b526cad92e5d24395e57738db7977749f25201`。Godot 4.6.3，分目录、独立用户存档。仅测新组合，未重跑估价、合堆或阶段全量。

## [QA-Shop-Bag](../../collaboration/qa/未解决区/QA-Shop-Bag.md) · 两版同样复制

自由模式标准装备，种子 1，选择大地，出生 6 → 商店 17。受控加钱 1000、给一件纱布 19。商店自然生成药草囊 13。通过 ShopScreen.take 取货，1920×1080 无头界面用 DragLayer 从纱布格中心拖放到包原点，确认 contents_of(13) 为 [19]。退出存盘后继续，走 17 → 6 → 17。每组独立运行，两版结果一致。

| 操作 | 存档 board / map 中药草囊 13 数量 | 重访玩家 / 商人余额 | 结论 |
|---|---|---|---|
| 空包离店 | 0 / 1 | 1000 / 133 | 正常 |
| 放入纱布，直接存盘退出 | 1 / 1 | 1000 / 133 | 复制 |
| 放入纱布，withdraw 返回 false，离店存读 | 1 / 1 | 1000 / 133 | 复制 |
| 放入纱布，成交后离店 | 1 / 0 | 952 / 181 | 仅付一次 |

磁盘逐项核对 run.json 内定义和 UID，重访再枚举双方棋盘与地面。纱布仍为一件。非空包移除警告与撤单失败直接相关。未验证带出、再次出售或旧污染档修复。

## 委托 × 托付 × 战败 × 仓库转移

两版均未观察到该路线重复记账或丢物。控制委托前置、物资和免费撤离点位置，调用真实服务和磁盘读写，不含自然游玩到达与实机验证。

1. 参照 test_hand_in_pick 的前置接取「查验材料」，初始声望 10、资金 1000。仓库铁矿石 1、2、3，锁住 3。上交 [1,1,3] 只交一件。满仓组加 76 件纱布。保存，种子 1 带 100 资金出征。
2. 参照 test_safe.stand_on 定位免费出口，open_safe 后从棋盘 transfer_auto 一件铁矿石到托付格，close_safe 封存。save_and_quit 后重建 GameFlow，continue_run，钱包 100、营地 900。用 RunState.fail 触发战败并由 GameFlow 结算。再读营地，死亡一次、托付到账一件、局内档已移除、资金 900。旧选择 [1,3] 被拒，交货数为 0。
3. 有空间时矿石直接入仓。满仓时 store_all 转入 0，重载后待置入仍有 1 件。出售两件纱布，重复传第一件 UID，实售 2、共收入 4。按填充顺序取前两件的组未能自动放下矿石，仍留待置入，交货进度 2/3。另组明确腾出 (0,0) 与 (0,1)，连续置入分别移动 1、0 件。
4. 有空间与腾出纵向空间两组交完剩余两件后重开，声望 15，仓库仅余锁定矿石 3，资金分别 900、904。重复交货与领取都拒绝。未模拟写盘中断、跨版本迁移或整个失败流程的真人操作。

## 采集与限制

临时探针命令为 `godot --headless -s /tmp/bagdrag.gd -- save`（另用 withdraw、control、paid）和 `godot --headless -s /tmp/chainqa.gd -- space`（满仓用 full，分别按填充顺序或纵向选两格）。两版共 14 次退出码均为 0，仅表示采集结束。无脚本异常。退出时均有 ObjectDB 和资源未释放日志，来源未定位。预期负例为旧 UID、锁定件和重复领取被拒。以下为两版经筛选的原始观测，item 行首数字 1 为玩家棋盘、0 为商店。

### e0289aff9

```text
bag-qadoc05-control
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
bag-qadoc05-save
QA drag true true contents [19]
WARNING: GridInventory.remove: uid 13 是非空的包，请改用 detach_bag
QA item 1 herb_pouch 13 (0, 3)
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
bag-qadoc05-withdraw
QA drag true true contents [19]
WARNING: GridInventory.remove: uid 13 是非空的包，请改用 detach_bag
QA withdraw false
WARNING: GridInventory.remove: uid 13 是非空的包，请改用 detach_bag
QA item 1 herb_pouch 13 (0, 3)
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
bag-qadoc05-paid
QA drag true true contents [19]
QA paid true
QA item 1 herb_pouch 13 (6, 0)
QA item 1 bandage 19 (6, 0)
QA revisit 952 181 {  }
chain-qadoc05-space
QA reloaded funds 900 deaths 1 ores [2, 3, 4] pending 0 rep 10 progress 1 done false
QA retry { "ok": false, "step": false, "done": false } claim { "ok": false, "done": false }
QA final funds 900 deaths 1 ores [3] pending 0 rep 15 progress 0 done true
chain-qadoc05-full
QA reloaded funds 900 deaths 1 ores [2, 3] pending 1 rep 10 progress 1 done false
QA sell { "count": 2, "funds": 4, "locked": 0, "favorite": 0 } move 0 retry 0
QA retry { "ok": false, "step": false, "done": false, "handed": 0 } claim { "ok": false, "done": false }
QA final funds 904 deaths 1 ores [3] pending 1 rep 10 progress 2 done false
vertical-qadoc05-full
QA reloaded funds 900 deaths 1 ores [2, 3] pending 1 rep 10 progress 1 done false
QA freed (0, 0) (0, 1)
QA sell { "count": 2, "funds": 4, "locked": 0, "favorite": 0 } move 1 retry 0
QA retry { "ok": false, "step": false, "done": false } claim { "ok": false, "done": false }
QA final funds 904 deaths 1 ores [3] pending 0 rep 15 progress 0 done true
```

### 59b526cad

```text
bag-check05-control
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
bag-check05-save
QA drag true true contents [19]
WARNING: GridInventory.remove: uid 13 是非空的包，请改用 detach_bag
QA item 1 herb_pouch 13 (0, 3)
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
bag-check05-withdraw
QA drag true true contents [19]
WARNING: GridInventory.remove: uid 13 是非空的包，请改用 detach_bag
QA withdraw false
WARNING: GridInventory.remove: uid 13 是非空的包，请改用 detach_bag
QA item 1 herb_pouch 13 (0, 3)
QA item 1 bandage 19 (4, 0)
QA item 0 herb_pouch 13 (0, 3)
QA revisit 1000 133 {  }
bag-check05-paid
QA drag true true contents [19]
QA paid true
QA item 1 herb_pouch 13 (6, 0)
QA item 1 bandage 19 (6, 0)
QA revisit 952 181 {  }
chain-check05-space
QA reloaded funds 900 deaths 1 ores [2, 3, 4] pending 0 rep 10 progress 1 done false
QA retry { "ok": false, "step": false, "done": false } claim { "ok": false, "done": false }
QA final funds 900 deaths 1 ores [3] pending 0 rep 15 progress 0 done true
chain-check05-full
QA reloaded funds 900 deaths 1 ores [2, 3] pending 1 rep 10 progress 1 done false
QA sell { "count": 2, "funds": 4, "locked": 0, "favorite": 0 } move 0 retry 0
QA retry { "ok": false, "step": false, "done": false, "handed": 0 } claim { "ok": false, "done": false }
QA final funds 904 deaths 1 ores [3] pending 1 rep 10 progress 2 done false
vertical-check05-full
QA reloaded funds 900 deaths 1 ores [2, 3] pending 1 rep 10 progress 1 done false
QA freed (0, 0) (0, 1)
QA sell { "count": 2, "funds": 4, "locked": 0, "favorite": 0 } move 1 retry 0
QA retry { "ok": false, "step": false, "done": false } claim { "ok": false, "done": false }
QA final funds 904 deaths 1 ores [3] pending 0 rep 15 progress 0 done true
```
