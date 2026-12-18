# MOD-156 证据：核心战首胜提交（普通难度，废墟 / 沙漏，开局直达核心打赢、不经宿主检查点）

命令：`godot --headless --path . --script res://tools/mod_156_core_clear.gd -- --out table.md`（退出码 0）

| 场景 | 资格 | 会解锁 | 会提示 | 结果 | 新增首胜 / 解锁 / 提示 | 之后 core_clears | 之后 pending_maps |
|---|---|---|---|---|---|---|---|
| 正常提交 | 是 | 是 | 是 | 成功 | ["free_mode"] / ["main:clockwork_hourglass"] / ["clockwork_hourglass"] | ["free_mode"] | ["clockwork_hourglass"] |
| 局内档写失败 | 是 | 是 | 是 | run_write_failed | [] / [] / [] | [] | [] |
| 局外档写失败 | 是 | 是 | 是 | meta_write_failed | [] / [] / [] | [] | [] |
| 沙漏（无后继） | 是 | 否 | 否 | 成功 | ["clockwork_hourglass"] / [] / [] | ["clockwork_hourglass"] | [] |
| 后继已解锁 | 是 | 否 | 否 | 成功 | ["free_mode"] / [] / [] | ["free_mode"] | [] |
| 提交后再提交 | 是 | 是 | 是 | already_cleared | [] / [] / [] | ["free_mode"] | ["clockwork_hourglass"] |
