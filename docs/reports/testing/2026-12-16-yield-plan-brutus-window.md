# 让手选件、负重操作窗与加工开关 · 主线独立核验

2026-12-16 · [开发交接](../../collaboration/推进/acceptance.md#yield-load) · [上次已验范围](2026-12-16-graft-live-brutus-load.md)

| 提交 | 独立核验 | 下一步 |
|---|---|---|
| [P07-L1-12 #1618](https://github.com/oZlUche/packsoudc/pull/1618) [`9ed981605`](https://github.com/oZlUche/packsoudc/commit/9ed981605dd0b5cf2e63d4e3d9452e2f08fe5338) | 线索与选件 70 项，独立规则 98 项。六组各 8 帧 | 接受 A1 主路径，继续 A2。战记与选牌回调单独处理 |
| [P07-L2-10 #1617](https://github.com/oZlUche/packsoudc/pull/1617) [`4b2708491`](https://github.com/oZlUche/packsoudc/commit/4b270849172f2dcc925b5dd5e7bf62250a7ae3a8) | 1388 项。六组各 31 步、30 帧，步骤差异 0 | 接受隔离演练，英文大号旅程画面另补，交记录后接园丁 |
| [P05-7 #1601](https://github.com/oZlUche/packsoudc/pull/1601) [`a6bc6caf0`](https://github.com/oZlUche/packsoudc/commit/a6bc6caf056e03c8efb569b9ec46e3e99c1ca69f) | 运行 30 项、界面 9 项 | 开关变化已核，尚缺检验线最终 B12 |

## 环境与命令

从上述提交分别提取 core、ui、assets、data、project.godot、tests、tools，独立工程与 HOME。Godot `4.7.1.stable.official.a13da4feb`。三次导入与以下四次定向均退出 0，定向套件跳过 0。命令在对应工程根目录分别运行。

```sh
"$GODOT" --headless --editor --import --path .
"$GODOT" --headless --path . -s res://tests/run_tests.gd -- /test_p07_skill_yield_run
"$GODOT" --headless -s res://tests/run_tests.gd -- /test_p07_skill_yield.gd
"$GODOT" --headless --path . -s res://tests/run_tests.gd -- /test_p07_brutus_load
"$GODOT" --headless --path . -s res://tests/run_tests.gd -- p05_rollback
```

图形使用 Mesa llvmpipe。起初 PATH 缺 xvfb-run，启动器退出 127，游戏未启动。将本机已有的 Xvfb 工具目录加入 PATH 后，中英文各小、中、大三档均完成。每次将 lang 设为 zh 或 en，tier 设为 small、medium 或 large，out 使用独立目录。下列两组命令各六次均退出 0。软件环境不支持垂直同步。日志与原图暂存云端工作目录 `/workspace/scratch/p07-1500`，未提交图片。

```sh
export LIBGL_ALWAYS_SOFTWARE=1 PACKSDC_TEXT_SIZE="$tier"
xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_skill_yield_run_shot.gd -- "$out" "$lang"
xvfb-run -a -s "-screen 0 1920x1200x24" "$GODOT" --path . --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_brutus_load.gd -- --replay --lang="$lang" --shot="$out"
```

## L1-12 选择谁先出手

对照 `ea31124ea` 后的新增局内状态、战斗结果读取、选牌附属位、战前选择与存读。安德烈乌斯奉技巧，种子 38，出生点 7。工具为连续战斗把生命上限调到 10000，调用战斗内容并推进选牌时机，不代表正常血量下的完整远征。

- 六组首战均产生线索，匕首自主 11 次、制式短剑 6 次，连击记录 23。跳过、关闭重开、下一次接受后战前入口可用。抽看中英大号 1、6、7、8 帧。选同一件拒绝并禁确认，最后保存的是制式短剑 (0,0) 让给匕首 (4,0)，实物编号 3→7。两件耗耐分别为 5、4，显示冷却 1 秒和 0.6 秒。
- 断言核单件、无连击、仅额外攻击不发线索，反向拒绝、取消、同名替换和改信失效。独立规则样本另核混合消耗拒绝及同刻条件。已停自主有判定分支，未取得该项单独实测证据。未证明真实战斗中发生让手、付费、断连收益、账号发现或下趟偏好。
- 图形运行每组 23 条字符串格式错误，来自战斗视图刷新战记时的 [叙述器第 173 行](https://github.com/oZlUche/packsoudc/blob/9ed981605dd0b5cf2e63d4e3d9452e2f08fe5338/core/battle/battle_narrator.gd#L166-L173)。每组另有两次选牌回调引用已释放对象。无头定向未出现这两类运行错误。前者见 [QA-Skill-Log](../../collaboration/qa/未解决区/QA-Skill-Log.md)，后者见 [QA-Brute-Delay](../../collaboration/qa/未解决区/QA-Brute-Delay.md)。均非预期拒绝。
- 退出残留单独记入 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md)。图形每组 12216～12258 个 ObjectDB 实例、6314 个资源，伴随渲染资源清场信息。无头流程 21144 个实例、5193 个资源，独立规则 255 个实例、5 个资源。未核持续增长。

## L2-10 负重与压舱操作窗

对照 `e0e7e74c0` 新增行程样本、界面、工具和测试。1388 项含原负重 118、战斗 96 与界面 1174。地图、长路、重量硬上限和对手存在构造输入。无真实远征写入。末步只关窗，工具核用户文件、全局随机流及物品编号不变。

- 负重 167 超样本上限 160 时不动，卸货至 155 后能走。核取消、存退、撤销、传送与跨章。核 2/4/6 秒格挡 10/8/5，恰好 40% 不回复、低于且存活时两层回 10、致死不续。旅程预约与未预约实扣 2/3，正常代价样本精英 2→1、普通 1→1。八牌演练差集为空。
- 抽看中文大号第 2、10、21、27 帧及英文大号第 16、24、28、29 帧。英文大号第 27 与 28 帧文件相同，旅程区未展示对应变化。步骤校验读取了数据，不足以确认可见结果。见 [QA-Brutus-Replay](../../collaboration/qa/未解决区/QA-Brutus-Replay.md)。不据此判定游戏结算错误。

## P05-7 配置边界

对照 `bc9d283bf` 仅变更 [ItemAffixes 读取与导入校验](https://github.com/oZlUche/packsoudc/blob/a6bc6caf056e03c8efb569b9ec46e3e99c1ca69f/core/inventory/item_affixes.gd)和回退用例。省略键保持三项全开，显式 JSON null 全关并有一条点名字段的导入诊断。子项 null 只关闭对应项，非表、非法值及未知项按预期拒绝或诊断。旧待选恢复仍随定向检查。没有重跑整阶段回归，独立 B12 需与最终代码一致。

[接枝简报](https://github.com/oZlUche/packsoudc/blob/9d66f44eab9bf912eef33303bc26078780f5cf5c/docs/collaboration/推进/2026-12-16-claude-1-P07-L1-11-nature-graft.md) 仅补记录和证据。开发者报告 486 套件、67345 项，全量退出 1，标注独占窗口与静态告警基线。未将其计为主线独立通过，未重复跑该代码。固定战点逃跑本轮只交设计。真人体验、实机及正式整合均未验证。
