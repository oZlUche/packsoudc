# P07 · 战前四秒、拾荒返程与换包撤离

2026-12-17 · [交接决定](../../collaboration/推进/acceptance.md#four-trip) · [运行输出、退出码与对照表](evidence/2026-12-17-p07-four-return-trip/results.txt)

Linux，Godot 4.7.1.stable.official.a13da4feb。三个候选独立检出，各用独立 HOME。12 个进程均退出 0，定向 6 套 2212 项断言通过，跳过 0。含上轮换包基础 95 项，不作新增覆盖数。此处仅为候选核心路线，未做全量回归或阶段放行。

| PR | 检出提交 | 选择器 | 结果 |
|---|---|---|---|
| [L1-22 #1731](https://github.com/oZlUche/packsoudc/pull/1731) | `a1bfa29f563fe50068192fb05a3a3bf2bc0baead` | `/test_p07_four_second` | 83 项，14 行同条件战斗对照一致 |
| [T10 #1729](https://github.com/oZlUche/packsoudc/pull/1729) | `793e6bf30d0ea8011c39dca14d1dbbc446352955` | `/test_p07_trial_return` | 核心 59，界面 388，中英各 20 步 |
| [T11 #1728](https://github.com/oZlUche/packsoudc/pull/1728) | `21d9d2b0211289e772da78ed5ea8a6c1c3a73030` | `/test_p07_trial_packing` | 基础 95，行程 82，界面 1505，中英各 32 步 |

## 复核方法

各版先 `godot --headless --import`，再 `godot --headless -s res://tests/run_tests.gd -- <选择器>`。战前表用 `godot --headless -s res://tools/p07/p07_four_second_table.gd -- "$out/four.md" zh`。T10 另跑 `godot --headless -s res://tools/p07/p07_trial_return.gd -- --table`。

演练分别取 `res://tools/p07/p07_trial_return.gd`、`res://tools/p07/p07_trial_packing.gd` 作为 script。英文图形参数 size 分别为 `--narrow` 和 `--size=1280x1000`。中文无头与英文图形回放均为大字，四遍零不符。

```sh
PACKSDC_TEXT_SIZE=large godot --headless -s "$script" -- --replay --lang=zh
PACKSDC_TEXT_SIZE=large xvfb-run -a -s '-screen 0 1920x1200x24' godot --rendering-driver opengl3 --audio-driver Dummy -s "$script" -- --replay --lang=en "$size" --shot="$out"
```

## 亲测结果

**L1-22 A1**　核对隔离上下文、时间轮与四行提取。洞察 1、2、3 层使敌方首次出手从 1.2 秒分别到 1.6、2.0、2.4 秒。第 2 层同拍样本己先敌后。抢先只把首件移到 0。耐力 6 的两件同拍，换序后先动与缺耐对象互换。首击全挡没有算掉血，4 秒计入，4.0001 秒排除。缺伤害信息时只该行未知。另在构造单刀盘上对真实敌人连续估算三次，正式编号、战斗计数、序列化局状态未变，随后的战斗前四秒和估算时刻吻合。未知敌人不推演。未验证 A2 战前页面、实际换装往返或隐藏信息的全部组合。

**T10**　从副本节点 8 回到 4 再走 5、6。late 事前多花 1 找到陶罐，等落空再付则失败。wait 等落空再付 1 达标，两种都用找到但多耗 2。dry 两次都空，无第三次。lucky 无额外支出即达标，连续走和逐步走所得同批。另核中断停在 4、第三次成功、已满、空池和时间不足。没有把前章或原有物品算进本段。抽看英文第 4、7 帧。

**T11 A2**　主测 767271490 的行程副本和 21d9d2b02 窗口。以自有 1 替换 B 后出发，存读仍是同一批，撤离先列短剑与伤药，再收 A、C，B 已在出发时归还，自有 1 回架。结算重入和结算后重复读回被拒，下一趟为新借件。满盘卸 C 提示三件放不下，取消未丢货，异款被拒，同款原位可换。以上拒绝均为预期负例。抽看英文第 23、28 帧。

两项演练回放均核对正式物品编号、随机流、隔离目录下文件无变化，键盘返回焦点有回放检查。未接实局掉落、正式仓库支付或平台实机。英文图形取帧仅抽看，不等同全部语言字号和真实鼠标命中。真人与实机统一后测。

## 工具与引用

L1-22 套件退出时报告 ObjectDB 10479、资源 4836，沿 [QA-Earth-Preview](../../collaboration/qa/未解决区/QA-Earth-Preview.md#four-exit) 追加样本。两次图形进程提示虚拟显示驱动不支持切换垂直同步，未中断回放。未见上述受测路线断言失败。

[L1-21 最新简报](https://github.com/oZlUche/packsoudc/blob/0bf9399242564a6f246951d04d893bee6f83ef50/docs/collaboration/推进/2026-12-17-claude-1-P07-L1-21-honor.md) 自测全量退出 1。相对上轮 56e996166，0bf939924 仅改文档，沿用[独立记录](2026-12-17-p07-honor-packing.md)，未重复计数。包外落点和借包联用未获实测结论。[检验线 #1732](2026-12-17-qa-trial-view.md) 的 T09 通过、T08 局部通过和共享显示问题仅作引用。
