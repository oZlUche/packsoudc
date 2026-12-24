# L2-15 手序、基石与 L1-15 战后页面复核

2026-12-16。接 [#1652](https://github.com/oZlUche/packsoudc/pull/1652) 及 [#1656](https://github.com/oZlUche/packsoudc/pull/1656)。两单保留 P2，范围限演练请求与模拟跨场支付。未见多扣次或重复加钱。#1647 头 7d991022c 相对 086f5c2b3 只增文档证据，#1642 头未变，两者沿用[上次复现](2026-12-16-qa-action-receipt.md)。已复测目录无变化，#1516、#1541、#1547 仍开放。#1657 是另一路关键词固定功能，未据其自测认定候选合流。

## QA-Action-Ledger

[#1653](https://github.com/oZlUche/packsoudc/pull/1653) 86cb8df16。按[规则](../../collaboration/推进/acceptance.md#pool-a1)，首手开眼力，候选为 13 和 12，费用 1。分原状态与 P.read_back 两组。

| 输入 | 两组实际表现 |
|---|---|
| 复制首次请求 | 正确回放，候选保持 |
| 只把第一手改第二手，编号不变 | **应拒绝，实际 ok、replay 均真，仍回首手候选** |
| 新号第二手，仍在选物 | busy |
| 同号跨遭遇 | stale |
| 同手，仅变能力参数 | 仍回首次候选，无重算 |

状态均不变。演练正常发号含敌人、遭遇和手序，异常由模块构造。建议回放前核手序，原测试第 81 行改为保留首包并另测换手拒绝，保留重复选物与跨遭遇对照。[输出](evidence/2026-12-16-qa-hand-page/pool.txt)退出 1，2 处不符。首次夹具未生成实物基石，不计入通过。

原实例用例仅含锁定、钉住和普通物。另以种子 74、7×7 棋盘边缘短剑、真实大地赐福进入战斗节点，前后分别重建原池。UID 3 入池，成为基石后 is_locked_by_player 为真，guarded 排除，池空。[补验](evidence/2026-12-16-qa-hand-page/stone.txt)退出 0，未发现基石误入。此为隔离实例入口，未接正式敌人物品。

## QA-Battle-Receipt 与 QA-Earth-Facts

[#1648](https://github.com/oZlUche/packsoudc/pull/1648) A2 36ba07fd2，头 946767ff8。实战种子 51，88→128，立即重复回调拒绝。再构造第二笔并把当前位置设为该节点，插入首笔 40，再提交第二笔 17。[页面与日志](evidence/2026-12-16-qa-hand-page/page.txt)退出 1。

- 同点第二笔显示和日志均误取 40，17 被拒。异点产生 4 行，日志为 17，原第二笔仍在结算中。两路已离页的首笔 gain=false，钱包保持 128。按原 ID 读仍无法纠正支付时错配。未在同步实局触发乱序。
- 种子 38，中英大号第 2 步支出后立即打印 115，等两帧截图前读取 105，与钱包一致，本战仍 +27。属工具时序，建议标注打印时点或在取帧时打印。
- 构造无物可搜的第 6 步中英出生提示在首图可见，到工具第 165 帧已消失。另走英文正常选点，选 7 成功，第 15 帧仍显示，提示层和卷轴均忽略鼠标，第 75 帧清空，向 8 移动成功。调用流程接口，未注入真实鼠标。[取帧摘要](evidence/2026-12-16-qa-hand-page/frames.txt)三次退出 0。合流版 7/8/9 列、两种 1280 分辨率、拖放、全部拾取及逃跑后重入仍待验。

## 复跑

Godot 4.7.1.stable.official.a13da4feb，分别导出候选，隔离 HOME，headless 导入均退出 0。将[脚本](evidence/2026-12-16-qa-hand-page/)去掉 .txt，项目根执行 `godot --headless -s <脚本路径>`，#1653 用 pool、stone，#1648 用 page。图形用 `PACKSDC_TEXT_SIZE=large xvfb-run -a -s "-screen 0 1920x1200x24" godot --rendering-driver opengl3 --audio-driver Dummy -s <脚本路径> -- <目录> en`，frame 另跑 zh，spawn 仅 en。无脚本错误或超时，独立探针无框架跳过统计。记录 V-Sync 不支持及退出时 ObjectDB、资源、纹理、RID、RenderingServer 清理日志。未做真人、实机或阶段全量。
