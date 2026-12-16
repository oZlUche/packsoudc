# P07 · 日神借明的出征预览与演练显示

2026-12-16 · 主 Codex 定向验收 · [交接决定](../../collaboration/推进/acceptance.md#sun-preview)

| 候选 | 亲测范围 | 最终结果 |
|---|---|---|
| [L1-05 #1540](https://github.com/oZlUche/packsoudc/pull/1540) [`080dbeb15fe6549ccea19ee6028f48b7d703f10a`](https://github.com/oZlUche/packsoudc/commit/080dbeb15fe6549ccea19ee6028f48b7d703f10a) | 1F 基线 `5a9e80cba` 上的线索、邀约、战前选择与预览 | 核心 74、场景 51，退出 0。主路径可接下一段 |
| [L2-02 #1538](https://github.com/oZlUche/packsoudc/pull/1538) [`ee903d3039a60cb75066e414bf63a6c63a7d2c9f`](https://github.com/oZlUche/packsoudc/commit/ee903d3039a60cb75066e414bf63a6c63a7d2c9f) | 与[上次](2026-12-16-faithless-and-sun.md)相比，仅换演练对照表控件和发现文案 | 核心 297、界面 515，退出 0。双语大字重放通过 |

两份代码独立导出。核对一线引入的 P07SunCarry、P07SunCarryEffect 与 UID 和二线 `86915c24e` 一致，未带演练样本。出征配置 [LIVE 为 false](https://github.com/oZlUche/packsoudc/blob/080dbeb15fe6549ccea19ee6028f48b7d703f10a/core/run/p07/p07_sun_run.gd)，本次只确认预览。

## 出征首段

1. [场景测试](https://github.com/oZlUche/packsoudc/blob/080dbeb15fe6549ccea19ee6028f48b7d703f10a/tests/ui/test_p07_sun_run_flow.gd)用安德烈乌斯、种子 38，打开候选开关并预设神殿资格，奉日神出发。优先走精英点，为跨入夜晚把生命上限调至 10000。战斗的昼夜线索与本局记录中的两件来源一致，战记有提示。未验证自然开局遇到线索的频率。
2. 使用经验控制进入普通选牌，跳过时三张牌和随机流不变，同一窗口重开不再提议。下次接受后走到战前，确认受光装备，存档中的实例与所选一致。开战读到对应的预览记录，战后清掉本场预约与锁定。面板单测另查取消、不可用项和相位含混。只读隔离尚缺有效对照，见 [QA-Sun-Run](../../collaboration/qa/未解决区/QA-Sun-Run.md)。
3. [核心测试](https://github.com/oZlUche/packsoudc/blob/080dbeb15fe6549ccea19ee6028f48b7d703f10a/tests/run/test_p07_sun_run.gd)比较同输入下去掉新增记录的战斗事件，预览不改伤害、不记发现。单独启用战斗规则的算例中，基础 10、白昼 11.5，让出 1.5，夜里取回 1.5。账号测试预置发现标志后验证去重与存读。两者都不能证明出征已经实际兑现或自然解锁。
4. **待交**。A1 要求在实际出征补同种子不选、选中兑现和未兑现对照。A2 的实战换件、极端相位、多段、失效、开关关闭与其他神对照仍待后续。未做阶段回归、真人体验或实机测试。

## 复跑与诊断

Linux，Godot 4.7.1.stable.official.a13da4feb，每份使用独立用户、缓存与临时目录。按上表顺序在对应候选根目录执行 `bash tools/test.sh --focus /test_p07_sun_run` 和 `bash tools/test.sh --focus /test_p07_sun_carry`。各命中两个套件，脚本错误和运行器非预期错误统计均为 0。

自动图形使用 Xvfb、Mesa llvmpipe、OpenGL 3，环境变量 PACKSDC_TEXT_SIZE=large。以下命令分别用于出征场景和演练，lang 取 zh 和 en。图形场景的 51 项已含在上表，不重复计数。

```bash
"$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tests/run_tests.gd -- /test_p07_sun_run_flow
"$GODOT" --path . --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_sun_carry.gd -- --replay --shot="$out" --lang="$lang"
```

- 出征图形场景 51 项退出 0，未输出逐屏截图。演练两语各 13 步、0 差异、12 张图、退出 0。抽看双件样本，两侧总计 808，首个昼击 46 → 40、夜击 80 → 86。中文注明本次演练满足发现条件。英文大字号需滚动查看下方内容。未核中小字号、所有文字及焦点。临时截图未归档。
- 工作区磁盘已满，改用内存盘。初次导出省略 docs，内容检查缺 gods.xlsx、techs.xlsx，补表后仍缺 techs.md，两轮脚本均退出 1。补回各自原提交中的表格与文档后两套均退出 0。图形首次未找到 Xvfb，改用现有可执行文件后成功。未改游戏、脚本或重新生成数据。
- 出征退出时仍报 10948 个 ObjectDB 实例、5200 个资源，图形退出另见 RenderingServer 与纹理清理日志，交检验线对照基线。未判作实局异常。无另列的预期负例报错。
