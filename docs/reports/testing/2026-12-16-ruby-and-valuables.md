# 血色红宝石 D 接入与六件贵重品同包验收

2026-12-16，Godot 4.7.2 Compatibility，1600×1000，48 fps。美术分支 codex/item-art-refresh，起始点 a744a5bc6。仅在美术分支接入。六件母图与[提示词](../../../tools/field_kit/masters/valuables_six/prompts.md)来自[绘画草稿 PR #1659](https://github.com/oZlUche/packsoudc/pull/1659) 的 70981fb55。云端使用内置 imagegen，按真实 ID 交付。原图只用于识别物品语义。

## 显示与验收范围

血色红宝石按[已确认的 D 版](2026-12-16-ruby-beat.md)播放。背包与右侧放大图都通过 ItemPainter.draw_art 取得运行时纹理。方位、叠放、遮罩和调色继续由原绘图路径负责。运行时在可见时更新共享渲染纹理，同尺寸共用。原有静态读取接口保留。纯无头模式回退静态图。

用 InventoryView、GridInventory 和数据文件中的 28 件道具占满 9×5 格，关闭稀有度底色，采用美术样板的普通亚麻包底。六件均为一格，未修改道具数据。两个版本都已接入红宝石 D，仅替换下列六个格子的贴图。坐标从左上角 (0,0) 开始。

| 道具 | 格子 | 方向 | 核验重点 |
|---|---|---|---|
| 罗盘 brass_compass | (2,0) | 俯视 | 指针竖直，纸面避开黄铜补光 |
| 青铜官印 bronze_official_seal | (2,1) | 正视 | 首稿像挂锁，改用伏狮钮、双层矮印台、朱砂底边 |
| 银质胸针 silver_brooch | (5,1) | 俯视 | 横针与蓝色宝石可辨，金属补光避开宝石 |
| 釉彩砚 glazed_inkstone | (6,2) | 俯视 | 墨池位于下沿，48 像素时偏细 |
| 鎏金指环 gilded_ring | (3,3) | 正视 | 环心留空，绿宝石在正上方 |
| 异化黑曜石 warped_obsidian | (5,3) | 俯视 | 内部紫裂纹，轮廓外没有独立闪光 |

## 复现

运行前创建两个输出目录 old 和 new。准备重绘前基线时，在独立测试副本里仅将上表六个 ID 在 assets/items 和 assets/items/@2x 下的 PNG 换成 a744a5bc6 的对应文件，保留本次 D 接入。重新导入，分别以 --baseline --proof old 和 --baseline --normal --record old 运行下列场景。`--baseline` 仅切换说明文字。恢复六件成品后执行以下核验。

```sh
godot --headless --import
godot --headless --script res://tools/field_kit/bake_valuables_six.gd
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/valuables_six.tscn -- --proof new
godot --rendering-method gl_compatibility --resolution 1600x1000 --fixed-fps 48 res://tools/field_kit/valuables_six.tscn -- --normal --record new
godot --headless --script res://tests/run_tests.gd -- test_item_art_201.gd test_blessed_art_205.gd test_board_art.gd
```

## 验证结果与边界

- 六张母图通过透明度、裁切和占格检查，烘焙 12 张成品。两档可见轮廓包围盒中心的单轴偏差均不超过 0.5 像素。重新烘焙的红宝石 60、160 像素 PNG 与定稿样板分别同哈希。共用着色器后的 ruby_sweep.tscn 复录 14 张截图，均与上一轮相同。
- 48、60、80 像素各检查一次。逐像素比较以 (606,508) 为中心的 9×5 背包区域，只有表中六格变化。原图与成品录像各 288 帧。按中心平均亮度高于静态与峰值的中点计，60 像素包内红宝石和放大图都在第 34～38、178～182 帧明显亮起，间隔 144 帧，即 3 秒。
- 实际游戏问题：本次混装内未发现重叠、邻格变化或动效错位。旧版青铜官印的辨识问题已按反馈改稿。小尺寸釉彩砚仍需要玩家判断。
- 测试工具：首轮预览脚本与 Control 的 _set_size 重名，烘焙脚本初版变量类型推导失败。修正后重跑成功。更新贴图后定向测试 3 套件共 163 项断言通过，跳过 0。
- 预期负向用例：用不存在的母图目录运行校验，收到 Missing master，未进入写回。未覆盖全量回归、正式对局、跨界面拖拽流程、导出包及多平台性能。
- 本地实机证据位于 `G:/CodexData/visualizations/2026/12/14/01a2757a-e65d-7b02-ae92-f42a141d2ff0/mixed/`，原图见根目录，重绘后见 after/ 的 compare.gif、mixed.gif、mixed.mp4、三档 mixed-*.png、proof.log、video.log 和 tests.log。素材验收及负向日志见根目录 bake6.log、negative.log。
