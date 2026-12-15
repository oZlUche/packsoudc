# 制作撤回后的选料、重试与批量出售

[QA-Craft-Order](../../collaboration/qa/未解决区/QA-Craft-Order.md) 已复现。main `3bc436113` 下发刷新时开发头仍为金档 `cdba50f43`。本次仅查已实现的制作和交易，不验收刷新。沿用[金档回归](2026-12-15-qa-gold-live.md)和[关档复测](2026-12-15-qa-gold-off.md)。

## 复现与边界

Godot 4.7.1 stable a13da4feb，以独立 HOME 在对应提交目录运行 `godot --headless -s <临时探针>`。下表四组均退出 0。每组从新局外测试档开始，分别正常提交、写失败后直接重试、写失败后重读再试。故障仅在隔离测试档临时文件路径创建同名空目录，完成后移除，沿用 test_p05_smithy_ui 的注入方法。撤回提示是预期负例。

| 场景 | 结果 |
|---|---|
| [金档默认打造](evidence/2026-12-15-qa-craft-order/default.txt) | 按缺陷单 UID 顺序备料。标准全真料写失败后，对照的 2–6 号材料置入序号变成 9–13。立即走无 picks 旧打造，木料从 4、6 变成 7、4。重读再试仍为 4、6。均只收 400 金 |
| [显式选料](evidence/2026-12-15-qa-craft-order/explicit.txt) | 相同输入改用 Smithy.fill_picks 选料传给 forge，三组均保留硬木板 7。该路径按价值、稀有度、UID 排序 |
| [紫档历史对照](evidence/2026-12-15-qa-craft-order/purple.txt) | ae7416a2b 另加细毛皮和麻绳卷，预置长弓已发现。用长弓真料制作触发写失败，再走大魔导杖旧打造，无 picks 同样只在立即重试组留下 6。故非金档或刷新引入 |
| [连续失败与出售](evidence/2026-12-15-qa-craft-order/sale.txt) | 不放硬木板，故障组连续两次失败。解除故障后标准制作只扣 400 金，成品 UID 7、词条与首次制作记录重载一致。旧报价拒绝。批量出售包含锁定 1、已耗 2–6 和两个 7，仅得 300 金。再读重售 0 件，余 9900 金、10000 尘，锁定物仍在 |

日志中 state 比较余额、制作次数、下一 UID、首制、图鉴、带出与按 UID 索引的实例字典（含页位，seq 单列）。disk 比较原存档字节。两者相等仍可能有内存顺序变化。选材初筛的jade_cicada 与紫晶洞不能顶该宝石格，未拿它们判定缺陷。

[旧配方预览](https://github.com/oZlUche/packsoudc/blob/cdba50f43/ui/game/smithy_panel.gd#L261-L269)使用 slot_picks，[选料窗确认](https://github.com/oZlUche/packsoudc/blob/cdba50f43/ui/game/meta_screen.gd#L943-L958)传显式选择。本次验证接口调用，未确认界面误扣，未做真人与实机测试。未修改项目代码或脚本。
