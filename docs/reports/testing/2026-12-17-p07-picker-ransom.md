# P07 · 连续试摆、预查、改星与求饶

2026-12-17 · 主 Codex 独立定向 · [命令退出码、断言、事件表、回放日志与帧哈希](evidence/2026-12-17-p07-picker-ransom/results.txt)

四个开发分支分开验证，六套件 **1737 项断言通过**，所选套件未报跳过。T07 退出清理仍有报错。此处只判断所列路线，未做阶段放行。

| 任务 | 实际运行代码 | 所选套件 | 结论 |
|---|---|---|---|
| [T07 #1749](https://github.com/oZlUche/packsoudc/pull/1749) | [28c9b0c30](https://github.com/oZlUche/packsoudc/commit/28c9b0c30c67155ce08fd03c8f8ba7ad4e56c086) | 27 + 56 | 目录往返通过，退出待查 |
| [T14 #1743](https://github.com/oZlUche/packsoudc/pull/1743) | [2ed09789b](https://github.com/oZlUche/packsoudc/commit/2ed09789bc35f21dd197131e09c70b98eb4a535a) | 1249 | 界面增量通过，51b6bd339 后补交件 |
| [T16 #1752](https://github.com/oZlUche/packsoudc/pull/1752) | [826fa032b](https://github.com/oZlUche/packsoudc/commit/826fa032bdb707993aa0a0dfd27e6d0443f0c0c3) | 85 | A1 表通过，d83f5c8ff 后补记录 |
| [T20 #1751](https://github.com/oZlUche/packsoudc/pull/1751) | [848fd72df](https://github.com/oZlUche/packsoudc/commit/848fd72dfd484318e0b7da8127a78b00a7848ff9) | 41 + 279 | 演练成交与重放通过 |

## 从万神院出发再回到原处

T07 在目录挂接目标选择窗，复用大地双盾和狩猎分标。大字窄屏从无信角色组打开选单，选狩猎仅展开，进大地移盾后 Esc 回大地行。再进狩猎换标记、战斗对照后返回狩猎行。选单 Esc 回目录。中文日志记录原滚动 121，返回 121，入口有焦点。核第 10 帧，仍在万神院。工具用按钮 pressed 信号、演练方法和 Esc，不能代替完整鼠标及手柄操作。未合测 L1-23 目录增量。

套件与截图进程均退出 0，但分别报 ObjectDB 19902、9851 和资源 4267、4266，含着色器、纹理与 RenderingServer 清理信息。日志省略逐纹理行。交 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#t07-end) 区分工具与运行时，当前未证实局内持续积累。

## 最后一次预查

T14 自 [ae6fb6a6f 的实测](2026-12-17-p07-check-escape.md)后变化集中于窗口、界面测试与回放。只重跑 UI 和回放。中文大字 22 步零不符。确认目标移至上方，无双样时拒选第二槽并标为演练。第 16 帧明示板甲原本不能鉴定，不能把「资格不变」解释为获得资格。跨件、固定槽、重复确认、换章、换同名件、重开均按演练脚本核对。开发自报样本签键盘不可达，交 [QA-Trial-Viewport](../../collaboration/qa/未解决区/QA-Trial-Viewport.md#t14-tabs)核对。

## 改星与首战盾

T16 只核规则和逐步记录，未模拟战斗胜负。FULL 路线 0 → 1 → 5 → 10 → 11，种子 20261216、20261217 共 10 行零不符。1 号去掉战斗后事件与搜索各 2/7，6 号邻接休息点 9，再去掉休息，各 2/6。两组种子改变实际替代类型，首战结论一致。

| 改点 | 首场战斗 | 余次 | 护盾 |
|---|---|---|---|
| 无 | 1 | 2 | 16 |
| 只改 6 | 1 | 1 | 8 |
| 只改 1 | 11 | 1 | 8 |
| 1、6 任一顺序 | 11 | 0 | 0 |

## 求饶时留下望远镜

T20 使用构造报价 100、钱包 40、机会 1。只交 B 抵 105，失去 B，不找零。只交 A 抵 60，未讨价付 40，讨价后付 0 并耗一次，保留 B。两件一起交抵 145，失去 B。钱包 39 且未讨价时拒付，改盘后旧报价失效，成交重发和读回不再扣，新请求被拒。均为预期分支。英文窄窗 23 步零不符，第 6 帧确认 A 已交、B 保留、钱包 40、余次 0。演练取原模块 plan、deal 的回执，不验证正式支付与存读。

## 复跑与限制

Godot 4.7.1 stable official a13da4feb，隔离 HOME。各 SHA 先执行 `godot --headless --import`。图形使用 Xvfb、OpenGL 3 兼容渲染、Mesa llvmpipe 和 Dummy 音频。G 代表 `godot --rendering-driver opengl3 --audio-driver Dummy`，H 代表 `godot --headless`。以下为各自项目根参数。屏幕默认 1920×1200×24，T07 截图用 1280×1000×24。回放设置 PACKSDC_TEXT_SIZE=large，LANG 为 zh、en。

```text
G -s res://tests/run_tests.gd -- /test_p07_pantheon_trials
G -s res://tools/p07/p07_pantheon_trials_shot.gd -- DIR LANG narrow
G -s res://tests/run_tests.gd -- ui/test_p07_trial_appraiser
G -s res://tools/p07/p07_trial_appraiser.gd -- --replay --lang=LANG --size=1280x1000 --shot=DIR
H -s res://tests/run_tests.gd -- /test_p07_trial_star
H -s res://tools/p07/p07_trial_star.gd -- --table
G -s res://tests/run_tests.gd -- /test_p07_trial_ransom
H -s res://tools/p07/p07_trial_ransom.gd -- --table
G -s res://tools/p07/p07_trial_ransom.gd -- --replay --lang=LANG --narrow --shot=DIR
```

首轮三份图形候选中英进程均退出 0，临时目录未跨进程保留，首轮仅记退出码。为保留证据，另取 T07、T14 中文和 T20 英文重放、套件与表格，连同 T16 无头结果都退出 0。断言按每套一次计。VSync 提示为环境限制。截图只作局部抽看，未覆盖全部字号、逐帧图形、T16 窗口、跨分支回归、真人或实机。
