# P07 · 协防、技巧让手与目标选单

2026-12-17 · 主线独立定向验证 · [命令输出与退出码](evidence/2026-12-17-p07-guard-skill-picker/results.txt) · [设计答复](../../collaboration/推进/acceptance.md#skill-timing)

三条开发分支分别运行，合计 1413 项断言通过。T06 布局检查有工具错误。未将三个版本合成一个游戏，也未放行阶段。

| 任务与提交 | 运行筛选 | 断言 / 套件 | 退出码 |
|---|---|---|---|
| [L1-20 A1 #1716](https://github.com/oZlUche/packsoudc/pull/1716) `86339df9b520c6b95acb95a10b427961840aae20` | /test_p07_marcus_guard | 98 / 3 | 0 |
| [T05 A1 #1715](https://github.com/oZlUche/packsoudc/pull/1715) `8b4a38478e158b507f193dfab662a974eda1a1de` | /run/test_p07_trial_skill | 121 / 1 | 0 |
| T05 A2 `04508c68395a73f7aac5704811f207f7397adfd2` | /ui/test_p07_trial_skill | 1016 / 1 | 0 |
| [T06 #1714](https://github.com/oZlUche/packsoudc/pull/1714) `49894bff3d3f519a25738c17c25c1f06ecf05a95` | /test_p07_trial_picker | 178 / 1 | 0 |

## 复跑方法

Godot 4.7.1.stable.official.a13da4feb，Linux，每个提交使用独立 HOME。先在项目根目录运行 `godot --headless --import`，再用 `godot --headless -s res://tests/run_tests.gd -- <筛选>`。四次导入均退出 0。比较 A1 与 A2，技巧新增界面、工具和测试，核心判定未变。

- T05 A1 运行 `godot --headless -s res://tools/p07/p07_trial_skill.gd -- --table`，四行基准 0 差异，退出 0。其余行作边界对照。
- T05 A2 与 T06 分别取工具名 `p07_trial_skill` 和 `p07_trial_picker`。中文运行 `PACKSDC_TEXT_SIZE=large godot --headless -s res://tools/p07/<工具名>.gd -- --replay --lang=zh`。
- 英文运行 `PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/<工具名>.gd -- --replay --lang=en --shot=<输出目录>`，仅 T06 追加 `--narrow`。四次重放均退出 0。英文大字本地取帧，T05 抽看提示、达标、错拍和回耐，T06 核看 8 帧。仓库留取帧名及运行摘录。

## 亲测结果

**协防。** 核过 L2-19 的计算规则、战斗受击和出征状态。玩家马库斯启用时，两面 5 的盾受 10 点攻击挡 7、余血 97，只记一次主盾。关掉挡 5，受 4 点最多记 4。构造四面 5 对照为 11 与 5。10 和 5 合为 12，胜过独立 11，遇 14 保持 14。主盾失效与恢复会切换生效编号，庇护与格挡取高。敌人和其他角色沿用原规则。尚未验证 A2 的实际 17 格换装、预览和回放一致性。

**技巧。** 匕首先、短剑接，耐力 7 两件均能付，3 不够短剑，均不达标。5 时原样匕首付 2 后短剑断连，所选匕首让出，短剑付 5，余 0，连击保留，双方各出手一次。晚一步的 1.0000 与 1.0001 秒分开判，改选同期的淬火匕首可达标。三件同刻拒绝，回耐样本 1 秒通过、2 秒显示已用。中英各 25 步零差异，核提示两级、改值清空、交换、撤销、重来、退出还焦与编号、随机流、文件隔离。

**目标选单。** 中英文各 11 步零差异。实际进入大地双盾，Esc 回选单、进入目标后移动再返回、关整组、重开退出。隔离测试覆盖长列表、重复、失效及空入口。模拟项不作其他神可用的证据。英文窄版为 460 宽容器，未上实机。

## 缺口与交接

- [QA-Trial-Picker-Fit](../../collaboration/qa/未解决区/QA-Trial-Picker-Fit.md) 记录 12 次滚动祖先错误及 32 次尺寸警告。保留往返结果，未确认全部尺寸的可见性。未复现实际游戏无法返回。
- 缺耐、错拍、第三件和已用均为预期负例。引擎退出仍有 ObjectDB、资源、RID 等清理日志，图形环境提示不支持切换垂直同步。未认定新增玩法缺陷或内存问题已解决。T05 A1 开发记录中的 warnings.sh 退出 3 为开发自测，本轮未复跑。
- 未做全量回归、全字号图形取帧、真实多神联调、真人或实机体验。开发按序接续，检验线处理工具和全量验证。L1-18 两项合并另据[检验线报告](2026-12-17-qa-probe-r2.md)，不计入以上断言。
