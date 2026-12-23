# 制作撤回顺序复测 · 2026-12-15

[QA-Craft-Order](../../collaboration/qa/已复测/QA-Craft-Order.md) 在 [#1378](https://github.com/oZlUche/packsoudc/pull/1378) 代码 92d7785e1 通过。6d357d31a 仅补简报。main 7be3d4c72 与刷新开发头 609297f09 均未包含该修复。结论限修复分支，开发线接入时需核对提交。

在导出的代码目录使用 Godot 4.7.1、隔离 HOME 与临时测试档。运行 `godot --headless -s res://tests/run_tests.gd -- /test_qa_craft_order /test_p05_smithy_ui /test_warehouse_163`，退出 0。[35、113、74 项](evidence/2026-12-15-qa-order-retest/stats.json)共 222 项，无失败、跳过或缺口。两条仓库缩页警告来自保护有物品的末页，属预期。未重跑无关阶段验收。

## 独立存档对照

沿用[修前步骤与失败证据](2026-12-15-qa-craft-order.md)，用临时 headless 探针依次走正常、失败后直接重试、失败后重读三组。用同名空目录占用测试档临时写入路径，确认撤回后解除。各探针退出 0，写失败提示为预期负例。

- [默认选料](evidence/2026-12-15-qa-order-retest/wood.txt)和[显式填满](evidence/2026-12-15-qa-order-retest/filled.txt)均消耗铁木枝 4、6，保留锁定紫晶柱 1、硬木板 7 和新杖 8，余额 9600 金、10000 尘。修前 cdba50f43 默认立即重试会留下 6。
- [双页对照](evidence/2026-12-15-qa-order-retest/tech.txt)由仓库科技一级派生两页，按顺序移 3、4、6、7 至第二页。两个故障组各连续撤回三次。逐次比较磁盘字节、余额、实例字典、仓库及逐件引用、页内顺序和置入序号，均一致。两页计数器保持 7、4。重读再锻与正常组相同。初筛直接增页未配科技，重读后页序不同，属夹具不一致，未作缺陷依据。
- [重复出售](evidence/2026-12-15-qa-order-retest/check.txt)不加硬木板。连续两次失败后原报价成功一次，重载旧报价拒绝。含锁定件、已耗材料和两次成品 UID 的批卖只入账 300 金，再读重售 0，最终 9900 金、10000 尘，制作次数 1。

未发现额外扣款、复制或丢失。未测真实磁盘故障、真人及实机。刷新三项仍按首验决定处理。
