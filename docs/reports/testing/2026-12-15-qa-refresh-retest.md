# 单槽刷新返修复测 · 2026-12-15

[#1375](https://github.com/oZlUche/packsoudc/pull/1375) 代码 4e677a130，简报 25a084e1a。main d1c5758ce。沿用[首轮证据](2026-12-15-qa-refresh.md)和[主线首验](2026-12-15-p05-refresh-core.md)。已含 #1378 的 92d7785e1，复用[制作撤回复测](2026-12-15-qa-order-retest.md)。本次仅关闭报价单，异常恢复与换新、首次付款告知继续暂缓，阶段交主线决定。

## 存档与回收

Godot 4.7.1 stable，导出对应提交，隔离 HOME。以 `godot --headless -s <临时探针>` 执行以下各组，最终均退出 0。空串表示成功。临时探针初版误用不存在的 sell，超时 124，改用 sell_item 后整组重跑，未采用失败运行数据。

- [Pending 退回](../../collaboration/qa/未解决区/QA-Refresh-Pending.md)。[原四个异常](evidence/2026-12-15-qa-refresh-retest/pending.txt)均拒绝换新，未多扣。[同快照双件](evidence/2026-12-15-qa-refresh-retest/target.txt)只改待选 UID 即转移保护并写错装备。另组原件可售 300 金，另一件仍可换新。正常对照没有串件，未发现普通支付可产生该异常。
- [Quote 通过](../../collaboration/qa/已复测/QA-Refresh-Quote.md)。沿用 80 金、40 尘的 A 与规则副本 100 金、40 尘的 B。重读后只接受 A，B 和截断前缀均拒绝，仍可换新，余额 920/960，操作号 1，见上述 pending 末组。另用 a358653f7 写已付未选择档，保留原报价，退出后让 4e677a130 直接读同一目录。[旧档无 key](evidence/2026-12-15-qa-refresh-retest/migrate.txt)，拒绝重交且快照不变，原 room 2 可正常选取，再读无重扣。不将缺凭据拒绝认作重复收费。
- [正常档对照](evidence/2026-12-15-qa-refresh-retest/normal.txt)沿用首轮双件、两次付费、重复 UID、结清重放。出售结局 1440/920，炼化结局 1140/1280，均无余件，读档重售和重复炼化收益为零。

## 图形复核

[Warn 退回](../../collaboration/qa/未解决区/QA-Refresh-Warn.md)。Xvfb 下运行 `xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s <临时探针>`，1600×1000。中英小中大各选件后等 6 帧触发第三条按钮。分别等 [12 帧](evidence/2026-12-15-qa-refresh-retest/ui.txt)和 [30 帧](evidence/2026-12-15-qa-refresh-retest/late.txt)再读取滚动区域与裁剪祖先交集，退出均为 0。visible 依次表示确认区外框、提示、付款键完全可见。中文大号与英文三档付款键未完整显示，英文大号提示也被裁。手动补调 reveal 后等 6 帧，late 两项依次为提示、付款键，六组均可见。取消均保持 1000/1000、操作号 0。同步 57 项通过不代表自动滚动完成。图形驱动不支持 VSync 的提示与业务无关。未测真人或实机。

## 跨局与回收入口

依 main 932b3b71a [覆盖清单](../../collaboration/qa/未解决区/QA-Process-Coverage.md)，在 4e677a130 用相同 headless 入口追加[出征撤离实录](evidence/2026-12-15-qa-refresh-retest/trip.txt)，退出 0。局外档跳过序章后分配 UID，加入掉落来源 kite_shield，flat 1、edge 2。刷新索引 1 并换新，1250 金、1000 尘变为 1230 金、990 尘，room 2 来源 process。采用 test_p05_purple.KIT、种子 86，GameFlow.begin 从仓库带出，选首个出生点，按 test_p04_loop 的最近免费撤离点走到 21，extract、finish_result、store_all，再从磁盘读回。

仓库 10 → 棋盘 7（source_uid 10）→ 结算与回仓 17。局内用 TempLayers.grant 注入大地守护作清除对照，未测自然触发。结算和读回均无临时层。相同定义与完整词条仅一件，锁位和来源未变，操作号 1，异位预览拒绝，同位可报价。初版测试档在序章奖励前手配 UID 引发冲突警告，已改由局外分配并重跑。退出时资源清理日志单列，未见运行时脚本错误。

检索 core/meta、core/run 和 ui/game，核对 [GameFlow](https://github.com/oZlUche/packsoudc/blob/4e677a130/core/run/game_flow.gd) 的 dissolve_items、sell_item 和 sell_selected。salvage 用于失效局内档的资产恢复，hunt_dismantle 属战斗效果。未找到独立装备拆解入口，本版记不适用。补槽分支起点仅含刷新，合流验证待实际候选。

## 返修版完整回归

独立 HOME、TMPDIR、WARN_PORT=6196，4e677a130 运行 `bash tools/test.sh --full`，[退出 0](evidence/2026-12-15-qa-refresh-retest/full.txt)。460 套、63017 项，失败、跳过、缺口均 0，38 类内容一致，静态警告、脚本错误、非预期错误均 0。空池和地图重试为预期负例，退出清理信息仍在。上述两项独立反例未被套件拦截。

[逐方法差集](evidence/2026-12-15-qa-refresh-retest/delta.tsv)与 a358653f7 的 62843 项对照，原 2153 个方法均保留，计数无下降。新增异常待选 76、图形提示 57、制作撤回 35，原 B9 增 5、文案增 1，共增 174。B9 将截断前缀的成功预期改为原始完整报价成功，并另验截断拒绝。计数本身不保证覆盖真实帧时序。
