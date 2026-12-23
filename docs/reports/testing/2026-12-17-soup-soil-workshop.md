# 12 月 17 日 · 背包预设、工坊和园丁两题

[裁决与下一步](../../collaboration/推进/acceptance.md#soup-and-workshop) · [分项输出](evidence/2026-12-17-soup-soil-workshop/results.txt) · [园丁演练回放与制表](evidence/2026-12-17-soup-soil-workshop/replays.txt)

Godot 4.7.1 stable a13da4feb。各版本独立导出 core、ui、data、assets、tests、tools 和 project.godot，分设 HOME、XDG_DATA_HOME，复制导入缓存后各执行一次 `godot --headless --import`。图形取 Xvfb、OpenGL 3、medium。下列记为主线定向亲测。未合并开发分支，未跑全量或真人实机。

### 背包预设

[MOD-03 A2 #1793](https://github.com/oZlUche/packsoudc/pull/1793) [03a91e9b2](https://github.com/oZlUche/packsoudc/commit/03a91e9b22503c2c7bcc30d13edcc355645a5848) 与 a44ff06c2 运行文件一致。无头 54 项、图形 31 项，均退出 0。借明一次选同名第二件，前两战自动锁 UID 8，移走后第三战为 rule / gone，未转绑第一件。每场一次开战点击。覆盖本场停用、恢复、分标、读回及无预设对照。两套退出均报对象和资源残留，图形另有纹理与渲染服务退出错误。功能路线可接续，清理未通过，已交 [QA-Entrust-Coverage](../../collaboration/qa/未解决区/QA-Entrust-Coverage.md#qa-1807)。未推断正式长局有相同问题。

### 工坊与物品

- [MOD-11 #1815](https://github.com/oZlUche/packsoudc/pull/1815) [50eed031b](https://github.com/oZlUche/packsoudc/commit/50eed031b17d0ddd1094bccc67bfdfc50f10edab) 两套 56 + 55 项及制表退出 0。核候选宿主调用真实服务，包含关闭后原样重交不重扣、未结前拒绝补槽与转移、已付结清后再次提交拒绝且重读保留新条。绿档关闭不扣料，白档可做，撤销覆盖后绿档可做。原铁匠铺仅核分流，不能据此声明所有档位、实际界面或原服务直调已受控。13 补真实入口。
- [MOD-08 #1806](https://github.com/oZlUche/packsoudc/pull/1806) [f2598a213](https://github.com/oZlUche/packsoudc/commit/f2598a213800ac7ad8a643f27ab058151468f8ba) 只独立执行分层检查，12 项通过，退出 0。对照旧版，写点表移到工具。开发报告 136 项含这组分层，未叠加计数。独行和走步资格由[检验线原单](../../collaboration/qa/未解决区/QA-Item-Compile.md)核差集。
- [MOD-12 #1802](https://github.com/oZlUche/packsoudc/pull/1802) 核对前后提交差异，分层 12 项及遭遇 80 项来自开发简报，本轮未重跑。旧快速层的依赖文字失败、窗口错误与告警未据此判定全部消除。

### 园丁

- [T36 #1809](https://github.com/oZlUche/packsoudc/pull/1809) [8e812ae49](https://github.com/oZlUche/packsoudc/commit/8e812ae49ac1774ee36308a4a4d6cb2a453c871d) 与交件头 257228956 运行文件一致。核心 65、界面 308 项。亲采梨和红果串下锅只剩 3 盾，加留籽得 9，赠梨拒绝且不开战。固定敌人打到 110/220 恰好半血不喝，打到 98 回复 24，有混种再回 8，连续低血不重复喝，致死不救。留籽额度先耗尽时下锅仍可能靠其他实物达到 9。中文普通、英文窄版无头及中文窄版图形分别 21 步零差异。
- [T38 #1814](https://github.com/oZlUche/packsoudc/pull/1814) [4d0e0a8f5](https://github.com/oZlUche/packsoudc/commit/4d0e0a8f5f5e2327b2d195870ea09233be70cb9a) 与交件头 7f4b3cf74 运行文件一致。核心 94、界面 442 项。先买黑豆借土，再买白菜。四格中仅亲采黑豆后改借白菜得到 6 盾，其他三格均 3 盾，四格都余 16 金。中文无头与英文窄窗图形分别 27 步零差异。两题均核撤销、重开、旧操作拒绝、焦点和用户文件不变。
- 两题测试、制表与回放均退出 0，未见 det == 0。上述材料不合格、重复结清和失效回调属于预期拒绝。T36 首次图形回放因无音频设备回退，改 Dummy 后另一次含上级目录的路径报着色器缓存创建失败。使用规范绝对路径和 Dummy 重跑仅余虚拟驱动垂直同步警告，T38 图形同样只有该警告。日志分列，未将环境提示当作玩法失败。其余字号、截图、完整快速层及正式出征未独立核验。

### 复现

分别在对应版本执行。图形命令使用独立数据目录的绝对路径。两题均在对应目录各跑一次制表和中文无头回放。T36 另跑英文窄版无头。图形回放 T36 取 zh，T38 取 en。

```sh
godot --headless --script res://tests/run_tests.gd -- /run/test_mod03_bag_plan
xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --script res://tests/run_tests.gd -- /ui/test_mod03_bag_plan_ui
godot --headless --script res://tests/run_tests.gd -- test_mod_11
godot --headless --script res://tools/mod_11_workshop.gd -- --table
godot --headless --script res://tests/run_tests.gd -- test_layering
# 依次替换 NAME 为 soup、soil
godot --headless --script res://tests/run_tests.gd -- test_p07_trial_NAME
godot --headless --script res://tools/p07/p07_trial_NAME.gd -- --table
godot --headless --script res://tools/p07/p07_trial_NAME.gd -- --replay --lang=zh
godot --headless --script res://tools/p07/p07_trial_soup.gd -- --replay --lang=en --narrow
xvfb-run -a godot --audio-driver Dummy --rendering-driver opengl3 --script res://tools/p07/p07_trial_NAME.gd -- --replay --lang=LANG --narrow
```
