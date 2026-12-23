# P07-T12 · 军功牌演练全落点与换题

2026-12-17 · 主 Codex · [#1734](https://github.com/oZlUche/packsoudc/pull/1734) [c70a9c3ed](https://github.com/oZlUche/packsoudc/commit/c70a9c3ed5fe334cb9209aff983b92a8baa0a61d) · [退出码、日志节选与帧哈希](evidence/2026-12-17-p07-honor-cells/results.txt)

**演练的落点规则及受测操作通过。无头模式有按键相关错误，留检验线确认。** 对照 [A1](2026-12-17-p07-honor-seed.md)，A2 增加铜阶、未参战、空间不足及缺格样本，调整换题历史，增加逐格对照、界面与回放。此次独立运行候选自带套件和工具，另按足迹核算两解。没有运行阶段全量。

## 规则和画面

- 六组合法落点按样本分别计数，银、金、铜、未参战各 35，空间不足 33，缺格 46，共 219。预期按棋盘占用、邻格、武器身份与空格数枚举，实测由预览和实际加成返回。两向缺失、受益名单和空格差异均为零。
- 构造盘 K3 占 (1,1)、(2,1)，K4 占 (1,2)、(1,3)。在 (0,2) 金阶靠斜邻触及 K3、右邻触及 K4，银阶少 K3。在 (0,1) 两者相反。其他交叠候选被物品占用。金阶两解均余 4 格。铜阶标位置、K4 未参战、余格不足和缺格对照均无达标点。
- 中英文各 25 步零不符。键盘移到 (0,2)，鼠标改选 (0,1)，核拒绝、两次撤销、换银金、换盘、重开及返回焦点。英文大字 1280×1000 第 5 帧可读金阶成功与剩 4 格，第 15 帧银阶可见缺 K3。轮换样本与坐标确认不操作正式拖放。
- **预期负例**包括指向已占、越界、原位和缺格。**待核工具问题**为套件 19 条、中文无头回放 8 条 `affine_invert` 的 `det == 0`，均退出 0。英文图形回放仅见 V-Sync 告警，不足以判断语言或显示后端的影响。交 [QA-Trial-Viewport](../../collaboration/qa/未解决区/QA-Trial-Viewport.md#t12-input)。
- **实局另列**。[检验线报告](2026-12-17-qa-honor-seed.md) 在 L1-21 实际拖放复现合法包外位置误红。本次不覆盖实局拖放、万神院入口、全字号组合、真人和实机。未将开发自测当作整体验收。

## 重放

独立副本和空 HOME，Linux，Godot 4.7.1.stable.official.a13da4feb。按下列顺序运行，五项均退出 0。定向 78 + 46 + 997 = 1121 项，3 套件跳过和未覆盖均为 0。共享截图目录未挂载，保留复现命令和关键帧哈希。

```sh
godot --headless --import
godot --headless -s res://tests/run_tests.gd -- /test_p07_trial_honor
godot --headless -s res://tools/p07/p07_trial_honor.gd -- --cells
PACKSDC_TEXT_SIZE=large godot --headless -s res://tools/p07/p07_trial_honor.gd -- --replay --lang=zh
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_trial_honor.gd -- --replay --lang=en --size=1280x1000 --shot="$HOME/shots"
```
