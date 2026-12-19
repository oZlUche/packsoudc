# MOD-569 入局转场首帧与释放（工具 tools/mod_569_map_reveal_finish.gd 生成）

环境：4.7.1-stable (official)，Linux，显示 headless；未渲染（无头运行），只做数值核对，不报视觉通过。窗口 1600×1600，预览 640×600。

## 一、手动推帧（补间每步 1/60 s）

| 情形 | 图 | 路径 | 种子 | 中心分离 px | 矩形洞 | 首帧复算不符 | 导演屏同首帧 | 第 0 帧叠层 | 释放帧 | _after_open | 跳过那下 | 释放时叠层 | 收掉 | 释放后点相邻点 | 视角离对准出生点 px | 站在出生点 | 判定 |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| ring_natural_7 | ring | 自然结束 | 7 | 0.0 | 否 | 0 | 是 | level_pick | 85 | 1 | — | level_pick | level_pick | 1 次 · 第 88 帧 | 0.0 | 是 | 过 |
| ring_skip_head_7 | ring | 开头跳过 | 7 | 0.0 | 否 | 0 | 是 | level_pick | 0 | 1 | 已释放 / 0 / Card2 | level_pick | level_pick | 1 次 · 第 3 帧 | 0.0 | 是 | 过 |
| ring_skip_tail_7 | ring | 末帧跳过 | 7 | 0.0 | 否 | 0 | 是 | level_pick | 83 | 1 | 已释放 / 0 / @CenterContainer@4440 | level_pick | level_pick | 1 次 · 第 86 帧 | 0.0 | 是 | 过 |
| ring_key_skip_7 | ring | 按键跳过 | 7 | 0.0 | 否 | 0 | 是 | level_pick | 0 | 1 | 已释放 / 0 / Hud_legend | level_pick | level_pick | 1 次 · 第 3 帧 | 0.0 | 是 | 过 |
| ring_off_7 | ring | 关闭动画 | 7 | — | — | — | 是 | level_pick | 0 | 1 | — | level_pick | level_pick | 1 次 · 第 3 帧 | 265.0 | 是 | 过 |
| ring_repeat_7 | ring | 重复结束 | 7 | 0.0 | 否 | 0 | 是 | level_pick | 85 | 1 | — | — | — | 1 次 · 第 87 帧 | 0.0 | 是 | 过 |
| ring_split_7 | ring | 自然结束 | 7 | 89.1 | 否 | 0 | 是 | level_pick | 85 | 1 | — | level_pick | level_pick | 1 次 · 第 88 帧 | 0.0 | 是 | 过 |
| ring_wait_7 | ring | 自然结束 | 7 | 0.0 | 否 | 0 | 是 | level_pick | 88 | 1 | — | — | — | 1 次 · 第 90 帧 | 0.0 | 是 | 过 |
| lattice_natural_7 | lattice | 自然结束 | 7 | 0.0 | 是 | 0 | 是 | level_pick | 85 | 1 | — | rules,level_pick | rules,level_pick | 1 次 · 第 88 帧 | 0.0 | 是 | 过 |
| lattice_skip_head_7 | lattice | 开头跳过 | 7 | 0.0 | 是 | 0 | 是 | level_pick | 0 | 1 | 已释放 / 0 / @CenterContainer@15580 | rules,level_pick | rules,level_pick | 1 次 · 第 3 帧 | 0.0 | 是 | 过 |
| lattice_skip_tail_7 | lattice | 末帧跳过 | 7 | 0.0 | 是 | 0 | 是 | level_pick | 83 | 1 | 已释放 / 0 / @CenterContainer@17169 | rules,level_pick | rules,level_pick | 1 次 · 第 86 帧 | 0.0 | 是 | 过 |
| lattice_off_7 | lattice | 关闭动画 | 7 | — | — | — | 是 | rules,level_pick | 0 | 1 | — | rules,level_pick | rules,level_pick | 1 次 · 第 3 帧 | 237.0 | 是 | 过 |
| lattice_split_7 | lattice | 末帧跳过 | 7 | 133.5 | 是 | 0 | 是 | level_pick | 83 | 1 | 已释放 / 0 / @CenterContainer@20388 | rules,level_pick | rules,level_pick | 1 次 · 第 86 帧 | 0.0 | 是 | 过 |
| lattice_wait_7 | lattice | 自然结束 | 7 | 0.0 | 是 | 0 | 是 | level_pick | 88 | 1 | — | rules | rules | 1 次 · 第 91 帧 | 0.0 | 是 | 过 |
| ring_natural_11 | ring | 自然结束 | 11 | 0.0 | 否 | 0 | 是 | level_pick | 85 | 1 | — | level_pick | level_pick | 1 次 · 第 88 帧 | 0.0 | 是 | 过 |
| ring_skip_head_11 | ring | 开头跳过 | 11 | 0.0 | 否 | 0 | 是 | level_pick | 0 | 1 | 已释放 / 0 / @HBoxContainer@24958 | level_pick | level_pick | 1 次 · 第 3 帧 | 0.0 | 是 | 过 |
| ring_skip_tail_11 | ring | 末帧跳过 | 11 | 0.0 | 否 | 0 | 是 | level_pick | 83 | 1 | 已释放 / 0 / @CenterContainer@26484 | level_pick | level_pick | 1 次 · 第 86 帧 | 0.0 | 是 | 过 |
| ring_key_skip_11 | ring | 按键跳过 | 11 | 0.0 | 否 | 0 | 是 | level_pick | 0 | 1 | 已释放 / 0 / Hud_legend | level_pick | level_pick | 1 次 · 第 3 帧 | 0.0 | 是 | 过 |
| ring_off_11 | ring | 关闭动画 | 11 | — | — | — | 是 | level_pick | 0 | 1 | — | level_pick | level_pick | 1 次 · 第 3 帧 | 251.0 | 是 | 过 |
| ring_repeat_11 | ring | 重复结束 | 11 | 0.0 | 否 | 0 | 是 | level_pick | 85 | 1 | — | — | — | 1 次 · 第 87 帧 | 0.0 | 是 | 过 |
| ring_split_11 | ring | 自然结束 | 11 | 89.1 | 否 | 0 | 是 | level_pick | 85 | 1 | — | level_pick | level_pick | 1 次 · 第 88 帧 | 0.0 | 是 | 过 |
| ring_wait_11 | ring | 自然结束 | 11 | 0.0 | 否 | 0 | 是 | level_pick | 88 | 1 | — | — | — | 1 次 · 第 90 帧 | 0.0 | 是 | 过 |
| lattice_natural_11 | lattice | 自然结束 | 11 | 0.0 | 是 | 0 | 是 | level_pick | 85 | 1 | — | rules,level_pick | rules,level_pick | 1 次 · 第 88 帧 | 0.0 | 是 | 过 |
| lattice_skip_head_11 | lattice | 开头跳过 | 11 | 0.0 | 是 | 0 | 是 | level_pick | 0 | 1 | 已释放 / 0 / @CenterContainer@37678 | rules,level_pick | rules,level_pick | 1 次 · 第 3 帧 | 0.0 | 是 | 过 |
| lattice_skip_tail_11 | lattice | 末帧跳过 | 11 | 0.0 | 是 | 0 | 是 | level_pick | 83 | 1 | 已释放 / 0 / @CenterContainer@39261 | rules,level_pick | rules,level_pick | 1 次 · 第 86 帧 | 0.0 | 是 | 过 |
| lattice_off_11 | lattice | 关闭动画 | 11 | — | — | — | 是 | rules,level_pick | 0 | 1 | — | rules,level_pick | rules,level_pick | 1 次 · 第 3 帧 | 237.0 | 是 | 过 |
| lattice_split_11 | lattice | 末帧跳过 | 11 | 133.5 | 是 | 0 | 是 | level_pick | 83 | 1 | 已释放 / 0 / @CenterContainer@42455 | rules,level_pick | rules,level_pick | 1 次 · 第 86 帧 | 0.0 | 是 | 过 |
| lattice_wait_11 | lattice | 自然结束 | 11 | 0.0 | 是 | 0 | 是 | level_pick | 88 | 1 | — | rules | rules | 1 次 · 第 91 帧 | 0.0 | 是 | 过 |

合计 28 个，判定通过 28 个。

「跳过那下」= 按下 + 松开推进视口后：按下后是否还在转场 / 点击是否穿透进视图（次数）/ 接收控件；按键跳过用 B（背包键）。「释放后点相邻点」= 释放并收掉叠层后在出生点相邻点上按下松开，视图发出的点击次数与所在帧。

### ring_natural_7 逐帧（每 6 帧一行）

| 帧 | 转场中 | 缩放 | 平移 | 节点前沿 | 装饰 | 纸半径 | 读数 | 叠层 | _after_open |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 是 | 0.284 | (132.2, 112.2) | 0.00 | 0.00 | 165 | 0.00 | level_pick | 0 |
| 6 | 是 | 0.284 | (132.2, 112.2) | 0.00 | 0.00 | 255 | 0.00 | level_pick | 0 |
| 12 | 是 | 0.284 | (132.2, 112.2) | 0.00 | 0.00 | 526 | 0.00 | level_pick | 0 |
| 18 | 是 | 0.306 | (149.1, 109.0) | 0.00 | 0.00 | 977 | 0.00 | level_pick | 0 |
| 24 | 是 | 0.369 | (193.6, 100.5) | 0.00 | 0.00 | 1608 | 0.00 | level_pick | 0 |
| 30 | 是 | 0.482 | (256.4, 88.5) | 0.00 | 0.00 | 2420 | 0.00 | level_pick | 0 |
| 36 | 是 | 0.655 | (328.5, 74.6) | 0.71 | 0.00 | 2420 | 0.00 | level_pick | 0 |
| 42 | 是 | 0.889 | (400.6, 60.8) | 1.43 | 0.14 | 2420 | 0.00 | level_pick | 0 |
| 48 | 是 | 1.161 | (463.5, 48.8) | 2.14 | 0.29 | 2420 | 0.00 | level_pick | 0 |
| 54 | 是 | 1.402 | (507.9, 40.3) | 2.86 | 0.43 | 2420 | 0.00 | level_pick | 0 |
| 60 | 是 | 1.507 | (524.8, 37.1) | 3.57 | 0.57 | 2420 | 0.00 | level_pick | 0 |
| 66 | 是 | 1.507 | (524.8, 37.1) | 4.29 | 0.71 | 2420 | 0.00 | level_pick | 0 |
| 72 | 是 | 1.507 | (524.8, 37.1) | 5.00 | 0.86 | 2420 | 0.00 | level_pick | 0 |
| 78 | 是 | 1.507 | (524.8, 37.1) | 5.00 | 1.00 | 2420 | 0.67 | level_pick | 0 |
| 84 | 是 | 1.507 | (524.8, 37.1) | 5.00 | 1.00 | 2420 | 1.00 | level_pick | 0 |
| 85 | 否 | 1.507 | (524.8, 37.1) | 全 | 1.00 | 撤 | 1.00 | level_pick | 1 |
| 88 | 否 | 1.507 | (524.8, 37.1) | 全 | 1.00 | 撤 | 1.00 | — | 1 |

## 二、真实帧（不手动推补间，等进程帧；看排版走帧后的视角）

| 情形 | 释放用了几帧 / 毫秒 | 释放时视角离对准出生点 px | 再走 10 帧后 px | 释放时叠层 | _after_open |
|---|---|---|---|---|---|
| real_ring_natural | 150 / 3089 | 0.0 | 0.0 | coach,level_pick | — |
| real_ring_off | 0 / 0 | 265.0 | 265.0 | level_pick | — |
| real_lattice_natural | 133 / 1325 | 0.0 | 0.0 | rules,coach,level_pick | — |
| real_lattice_off | 0 / 0 | 237.0 | 237.0 | rules,level_pick | — |
