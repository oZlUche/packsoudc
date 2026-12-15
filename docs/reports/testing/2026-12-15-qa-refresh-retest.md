# 单槽刷新返修复测 · 2026-12-15

[#1375](https://github.com/oZlUche/packsoudc/pull/1375) 代码 4e677a130，简报 25a084e1a。main d1c5758ce。沿用[首轮证据](2026-12-15-qa-refresh.md)和[主线首验](2026-12-15-p05-refresh-core.md)。已含 #1378 的 92d7785e1，复用[制作撤回复测](2026-12-15-qa-order-retest.md)。本次仅关闭报价单，异常恢复与换新、首次付款告知继续暂缓，阶段交主线决定。

## 存档与回收

Godot 4.7.1 stable，导出对应提交，隔离 HOME。以 `godot --headless -s <临时探针>` 执行以下各组，最终均退出 0。空串表示成功。临时探针初版误用不存在的 sell，超时 124，改用 sell_item 后整组重跑，未采用失败运行数据。

- [Pending 退回](../../collaboration/qa/未解决区/QA-Refresh-Pending.md)。[原四个异常](evidence/2026-12-15-qa-refresh-retest/pending.txt)均拒绝换新，未多扣。[同快照双件](evidence/2026-12-15-qa-refresh-retest/target.txt)只改待选 UID 即转移保护并写错装备。另组原件可售 300 金，另一件仍可换新。正常对照没有串件，未发现普通支付可产生该异常。
- [Quote 通过](../../collaboration/qa/已复测/QA-Refresh-Quote.md)。沿用 80 金、40 尘的 A 与规则副本 100 金、40 尘的 B。重读后只接受 A，B 和截断前缀均拒绝，仍可换新，余额 920/960，操作号 1，见上述 pending 末组。另用 a358653f7 写已付未选择档，保留原报价，退出后让 4e677a130 直接读同一目录。[旧档无 key](evidence/2026-12-15-qa-refresh-retest/migrate.txt)，拒绝重交且快照不变，原 room 2 可正常选取，再读无重扣。不将缺凭据拒绝认作重复收费。
- [正常档对照](evidence/2026-12-15-qa-refresh-retest/normal.txt)沿用首轮双件、两次付费、重复 UID、结清重放。出售结局 1440/920，炼化结局 1140/1280，均无余件，读档重售和重复炼化收益为零。

## 图形复核

[Warn 退回](../../collaboration/qa/未解决区/QA-Refresh-Warn.md)。Xvfb 下运行 `xvfb-run -a godot --rendering-driver opengl3 --audio-driver Dummy -s <临时探针>`，1600×1000。中英小中大各选件后等 6 帧触发第三条按钮。分别等 [12 帧](evidence/2026-12-15-qa-refresh-retest/ui.txt)和 [30 帧](evidence/2026-12-15-qa-refresh-retest/late.txt)再读取滚动区域与裁剪祖先交集，退出均为 0。visible 依次表示确认区外框、提示、付款键完全可见。中文大号与英文三档付款键未完整显示，英文大号提示也被裁。手动补调 reveal 后等 6 帧，late 两项依次为提示、付款键，六组均可见。取消均保持 1000/1000、操作号 0。同步 57 项通过不代表自动滚动完成。图形驱动不支持 VSync 的提示与业务无关。未测真人或实机。
