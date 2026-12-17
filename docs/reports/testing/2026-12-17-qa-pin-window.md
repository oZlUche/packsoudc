# 军功牌落点、单盾窗口与短按钮复测

2026-12-17 · 检验线 · 对照 main bd5870780。[定向输出、脚本与截图校验值](evidence/2026-12-17-qa-pin-window/results.txt)。各支分开导入，结论只覆盖对应修复头。未合并候选，未作阶段放行。

## QA-Honor-Placement · P2

[修复 #1747](https://github.com/oZlUche/packsoudc/pull/1747) 代码 97a4c1849，头 22c9e6b11，目标 collab/p07-l1-21-marcus-honor-run-r1。复用[原复现](2026-12-17-qa-honor-seed.md)的 pin、keys 脚本，分别放到隔离副本 tests/ui/test_qa_pin.gd、test_qa_pin_keys.gd。

- 原来 6 项失败的落点检查现为 56/56。原包型从 (3,1) 拖回 (3,2) 或 (6,4)，开关两档均绿色。仅开启时显示包内空格 8 → 9，松手实际回到 9。两档存读均还原 (6,4)。越界 (-1,1) 仍拒绝。
- 图形视口送入 Q、E、Esc，旋转 0 → 3 → 0，取消后回原位。再顶替 (2,0) 匕首后取消，现场及存读后 UID 1、25、26 各在棋盘一次，仓库没有副本。被顶替者原格已占，自动装填警告符合预期。
- 借包 17 → 16 → 17 同版、精英实记 7 → 10、多格单件、纯盾和组合拖动仍待补验。原单只关闭合法空地预览子项。
- 以上脚本分别 56、24 项，另由检验线运行 test_qa_honor_placement_ui 和 test_p07_marcus_honor_run_flow 两套件 38、56 项，含普通匕首不能放到包外。共 174 项通过。

## QA-Trial-Viewport · 两支分别复测

[原复现](2026-12-17-qa-trial-view.md)。两支均从 937d14acf 分出，目标 collab/p07-l2-17-andreus-combos-r1。修复线自报全量进程退出 1，提到既有警告与独占窗口错误。本轮未独立跑全量，不作全量通过结论。

### [#1745](https://github.com/oZlUche/packsoudc/pull/1745) · P2 单盾裁切通过

fix/QA-Trial-Viewport-P2-r1，代码 8eff664c1，头 f39749c12。test_qa_trial_viewport.gd 23 项通过。view1745.gd 关闭根视口内容缩放，中文大号，1600×950 与 900×950 分别得到 1180×740 与 846×530 子窗。窄窗截图可见右栏、天光和返回。两种宽度各 49 个格心反算无错，均向根视口发送鼠标移动和按下、释放，天光切换、返回关窗成功。这里只核格心转换，未逐格拖放，另两种子窗仅套件覆盖。该支没有 #1740，短按钮仍可复现 39 < 40。

### [#1740](https://github.com/oZlUche/packsoudc/pull/1740) · P3 短按钮通过

fix/QA-Trial-Viewport-P3-r1，代码 128c3c3d9，头 7272f73ea。test_stone_chips.gd 76 项通过。view1740.gd 在 900×850 将中文「探 1、探 2、探 3」放在同一行，普通态三档截图九处数字完整。UiPalette.cjk_font 在 18、20、23 号下「探 1」可用和所需宽分别为 32/32、35/35、40/40 像素。其他页面及两修复叠加未测。

## 运行与限制

Godot 4.7.1.stable.official.a13da4feb，隔离副本、各进程独立 HOME。三次 --headless --import，六次 -s res://tests/run_tests.gd -- 加[记录](evidence/2026-12-17-qa-pin-window/results.txt)中的筛选串，另用 -s 运行同目录两份 view 脚本（去掉 .txt，-- 后传截图目录）。keys 和 view 使用 Xvfb 1920×1200、Mesa llvmpipe、gl_compatibility、Dummy 音频，其余无头。

11 个进程均退出 0，六个套件合计 273 项通过、失败 0、跳过 0、套件报未覆盖 0。无 SCRIPT ERROR。图形脚本按截图和事件结果判定。VSync 不支持为环境提示。退出仍有资源、着色器、纹理及 RenderingServer 清理报错，沿 QA-Earth-Preview 跟踪，未判定局内积累。摘要省略逐纹理明细，共享目录未挂载，完整日志和截图保留于工作区 /workspace/qa-1747.zip。未测真人、实机或阶段全量。
