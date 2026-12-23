# QA-Craft-Order · 标准制作写档失败改变后续默认扣料

**2026-12-15 修复分支复测通过。** [#1378](https://github.com/oZlUche/packsoudc/pull/1378) 代码 92d7785e1，简报 6d357d31a。单页与跨页均保留硬木板，定向 222 项通过。[证据](../../../reports/testing/2026-12-15-qa-order-retest.md)。尚未并入金档或刷新线。

## 原始记录

**历史服务层问题，待 Claude 修复，排查线复测。** 仅确认无显式选料的旧打造接口和材料预览数据受影响。普通并行，不阻塞刷新。未证实界面确认后扣错、净损或重复扣款。

[开发 #1367](https://github.com/oZlUche/packsoudc/pull/1367) · main `3bc436113` · 金档与刷新起点 `cdba50f43` · 紫档 `ae7416a2b` 也复现。依据 [标准制作失败应退回提交前状态](https://github.com/oZlUche/packsoudc/blob/cdba50f43/core/run/game_flow.gd#L1017-L1055)和[同档按仓库顺序取料](https://github.com/oZlUche/packsoudc/blob/cdba50f43/core/meta/smithy.gd#L55-L74)。

1. 隔离局外档已带出大魔导杖，铁匠铺和法杖工艺均 3 级，金尘各 10000。仓库按 UID 1–7 加入锁定紫晶柱、普通紫晶柱、秘银锭、铁木枝、秘银锭、铁木枝、硬木板。先正常保存，取全真料报价。
2. 对照组直接调用 GameFlow.forge(&"smith_grand_magus_staff")，不传 picks。实验组先用目录占住该测试档 AtomicFile.tmp_path，执行一次同配方 standard_craft 全真料，收到写入失败撤回后移走空目录。原会话执行相同 forge。第三组撤回后先重读再 forge。
3. 预期三组均消耗木料 4、6，保留 7。实际仅实验组的 Smithy.slot_picks 改选 7、4，读回确认留下 6，硬木板 7 被消耗。失败本身未扣账，磁盘未变。三件木料同档同价。[原始证据及边界](../../../reports/testing/2026-12-15-qa-craft-order.md)。

[移出与放回](https://github.com/oZlUche/packsoudc/blob/cdba50f43/core/inventory/grid_inventory.gd#L416-L453)使材料重新插到容器末尾并重分配 placed_seq。slot_picks 依赖 items() 顺序。只恢复坐标或序号不足以恢复该顺序。请在失败分支保留原仓库引用、物品引用、枚举顺序及置入序号，不改正常选料优先级。保留原短剑回滚断言，增加上述同价异物、立即重试与重读对照。验收还须覆盖显式填满、锁定物、报价、资金与重复出售。无需设计裁决。请从含缺陷的开发线切 fix/QA-Craft-Order，回填 PR、SHA、命令和退出码。
