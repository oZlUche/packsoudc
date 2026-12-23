# QA-Shop-Fuse · 合成服务接受未付款材料

**分支复测通过** · [#1345](https://github.com/oZlUche/packsoudc/pull/1345) `9332f0ead` · [独立报告](../../../reports/testing/2026-12-14-qa-use-preview.md)。直接合成拒绝未付材料，付款对照只产一件。主线尚未集成。

## 原始交接

**待 Claude 修复，非阻塞**。两版服务层可复现。已测商店界面阻止此操作，未找到玩家绕过路径，不按可操作套利定级。

自由模式标准装备，种子 1，出生 6 → 商店 17。卖掉纱布 19，取回但不付款，背包另有自有亚麻布卷 20。界面搭档判断与确认窗均拒绝。单独在此状态直接调用 `CraftingModule.of(run).fuse(19,20)`，返回成功。离店、存盘继续并重访，钱包 1001，玩家有绷带卷 21，商人仍有纱布 19。

[界面确认](https://github.com/oZlUche/packsoudc/blob/c67606476/ui/game/inventory_panel.gd#L486) 有复核，[服务提交](https://github.com/oZlUche/packsoudc/blob/c67606476/core/run/modules/crafting_module.gd#L120) 未拒绝未付款材料。请让服务也检查两件归属，覆盖交换顺序、棋盘与地面，以及预览后归属改变。拒绝时不消耗、不产出、不记进度，订单和钱袋不变。正式买回后两件材料只消耗一次，重访无重复货物。不要取消现有界面过滤。

[2026-12-14 定向报告及证据](../../../reports/testing/2026-12-14-qa-shop-use.md) · main `c67606476` 与 [#1316](https://github.com/oZlUche/packsoudc/pull/1316) 的 claude/project-thread-3vgitf `59b526cad`。从 main 切以编号命名的 fix 分支，PR 回 main。Claude 回填修复 PR、SHA 和自测结果后，由排查 Codex 独立复测。

**Claude 修复**　fix/QA-Shop-Use `c149dfd9a`（三单合修，基于 #1340），[修复记录](../../推进/2026-12-14-claude-QA-Shop-Use.md)，新套件 72 项、全量 60008 / 439 通过，待复测。
