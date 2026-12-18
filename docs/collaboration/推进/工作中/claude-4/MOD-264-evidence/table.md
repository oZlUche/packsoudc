# MOD-264 宝箱长按、松手回退与离开资格

原 LockHold（1 秒走满、松手 2 倍速回退，除非另写）。原开箱入口用计数替身。工具：`tools/mod_264_chest_hold.gd`。

| 组 | 末态 | 进度 | 信号 | 交回 | 原入口调用 | 多出秒数 | 能走 | 对账 | 逐步（秒 动作→状态 进度） |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A 60 帧按满 | unlocked | 1.000 | 1 | 1 | 1 | 0.000 | 不能 | 无差 | 0.00 press_mouse→holding 0.00<br>1.00 unlocked→unlocked 1.00<br>1.00 handed→unlocked 1.00 |
| B 4 帧（0.3 秒一帧） | unlocked | 1.000 | 1 | 1 | 1 | 0.200 | 不能 | 无差 | 0.00 press_mouse→holding 0.00<br>1.20 unlocked→unlocked 1.00<br>1.20 handed→unlocked 1.00 |
| C 一步 5 秒 | unlocked | 1.000 | 1 | 1 | 1 | 4.000 | 不能 | 无差 | 0.00 press_mouse→holding 0.00<br>5.00 unlocked→unlocked 1.00<br>5.00 handed→unlocked 1.00 |
| D 按 0.5 → 松 0.1 → 再按 0.8 | unlocked | 1.000 | 1 | 1 | 1 | 0.100 | 不能 | 无差 | 0.00 press_mouse→holding 0.00<br>0.50 release→releasing 0.50<br>0.60 press_mouse→holding 0.30<br>1.40 unlocked→unlocked 1.00<br>1.40 handed→unlocked 1.00 |
| E 按 0.4 → 松 0.3（回到零） | idle | 0.000 | 0 | 0 | 0 | 0.000 | 能 | 无差 | 0.00 press_mouse→holding 0.00<br>0.40 release→releasing 0.40 |
| F 鼠标 + 确认键，先松鼠标 | releasing | 0.400 | 0 | 0 | 0 | 0.000 | 能 | 无差 | 0.00 press_mouse→holding 0.00<br>0.00 press_key→holding 0.00<br>0.00 press_mouse→holding 0.00<br>0.30 release_one→holding 0.30<br>0.60 release→releasing 0.60 |
| G 按着想走 → 松手 → 走 | releasing | 0.800 | 0 | 0 | 0 | 0.000 | 不能 | 无差 | 0.00 press_mouse→holding 0.00<br>0.80 leave_refused→holding 0.80<br>0.80 release→releasing 0.80<br>0.80 left→releasing 0.80 |
| H 零回退：按 0.9 → 松 | idle | 0.000 | 0 | 0 | 0 | 0.000 | 能 | 无差 | 0.00 press_mouse→holding 0.00<br>0.90 release→idle 0.00 |
