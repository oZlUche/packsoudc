# P07 · 最后一次预查和带两件脱身

2026-12-17 · 主 Codex 独立定向 · [结果、事件表、回放断言与帧摘要](evidence/2026-12-17-p07-check-escape/results.txt)

两份候选各自在自己的提交运行，核心路线通过。合计 1911 项断言，五套件无跳过。两张卡尚在开发，本次不放行阶段。

| 任务 | 实测提交 | 图形套件与各语言回放 |
|---|---|---|
| T14 [#1743](https://github.com/oZlUche/packsoudc/pull/1743) | [ae6fb6a6f1ca38bc20badbb563484902adec4e1f](https://github.com/oZlUche/packsoudc/commit/ae6fb6a6f1ca38bc20badbb563484902adec4e1f) | 119 + 87 + 1245，1280×1000，中英大字各 22 步 |
| T18 [#1746](https://github.com/oZlUche/packsoudc/pull/1746) | [1691d06ac94b30bb271360a52b425e3872a0215c](https://github.com/oZlUche/packsoudc/commit/1691d06ac94b30bb271360a52b425e3872a0215c) | 42 + 418，1600×900 内限宽 900，窗口宽 846，中英大字各 25 步 |

## T14 · 只有一查，能否多看一槽

核对相对 L2-12 的演练、窗口和测试差异。带 08P2，先在两件旧装备各用一查，选阔剑 1401 的槽 0、1，确认后只扣一次，新增两槽，本章剩零，本趟鉴定未用。中文第 10 帧能同时读到两槽、花费和鉴定状态。查一槽、跨两件、固定槽、已看一槽再查两槽均不能冒充两条新增信息。换成同名 1501 后旧请求失效，重选新实例可达标。关窗再开保留已看记录，不保留未确认选择。A1 表 23 行，A2 表 15 行，零差异。

## T18 · 达到七成之后仍可能开战

核对相对 L2-16 的演练取值和判题路径。E1 取 #13 和 #14，轻装不探 60%，先探 1 达 70%，换序也成立。探 2 仍 70% 但超时。仅一件 85% 仍缺一件，单格加短剑 55%，两件构造重 58 后进入吃力档为 60%。待选中不以估值过关。

对同一目标用两个种子确认，首掷 69 脱身，70 开战。重发和读回 69 样本不改结果。英文第 14 帧能同时读到两件、70% 达标和掷出 70 后开战。另走查丢件及再遇同敌。上述拒绝和失败分支符合预期。

## 复跑与范围

使用 Godot 4.7.1 stable official a13da4feb，分开 HOME。各提交在项目根先用 `--headless --import`。下列 NAME 分别替换为 appraiser 和 escape，LANG 取 zh、en，SIZE 分别为 `--size=1280x1000`、`--narrow`。图形命令在 Xvfb 1920×1200×24 下运行，Mesa llvmpipe，截图分别放临时目录。

```text
godot --rendering-driver opengl3 --audio-driver Dummy -s res://tests/run_tests.gd -- /test_p07_trial_NAME
godot --headless -s res://tools/p07/p07_trial_NAME.gd -- --table
PACKSDC_TEXT_SIZE=large godot --rendering-driver opengl3 --audio-driver Dummy -s res://tools/p07/p07_trial_NAME.gd -- --replay --lang=LANG SIZE --shot=DIR
```

两次导入、两次套件、两次表和四次回放均退出 0。VSync 不支持为图形驱动提示，未见本轮游戏或工具阻塞。共享截图目录未挂载，仓库保留文本证据和帧哈希，图像仅作本地抽看。未逐帧审图，未覆盖跨分支整合、全阶段回归、真人体验与实机。后续按交件差异续核，整合回归由检验线负责。
