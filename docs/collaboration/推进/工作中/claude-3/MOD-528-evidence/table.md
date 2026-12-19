# MOD-528 独立进程对照

每例：独立账每次生长（片 / 轮 / 成员数 / 上限 / 停因 / 占到的点），抢占点（轮、点、两片、谁占到），收尾（片、长成数、吸收岔出点、保留、最终数），宿主区块表，一致，最终校验。

| 参数 | 退出 | 生长 | 抢占 | 收尾 | 区块表 | 一致 | 校验 |
|---|---|---|---|---|---|---|---|
| `--seed=1` | 0 | 1 spawn 1/4 grew →8；1 pass 2 2/4 grew →9；1 pass 3 3/4 no_frontier；1 pass 4 3/4 no_frontier | 无 | 1 3 吸收否 保留是 3 | {"1": [8, 9, 17]} | True | 通过 |
| `--seed=1 --soft=3` | 0 | 1 spawn 1/3 grew →8；1 pass 2 2/3 grew →9；1 pass 3 3/3 cap；1 pass 4 3/3 cap | 无 | 1 3 吸收否 保留是 3 | {"1": [8, 9, 17]} | True | 通过 |
| `--seed=1 --min=5` | 0 | 1 spawn 1/5 grew →8；1 pass 2 2/5 grew →9；1 pass 3 3/5 no_frontier；1 pass 4 3/5 no_frontier | 无 | 1 3 吸收是 保留否 4 | {} | True | {"zone_missing": 1} |
| `--seed=2` | 0 | 1 spawn 1/4 grew →37；1 pass 3 2/4 grew →30；1 pass 4 3/4 grew →36；1 pass 5 4/4 cap | 无 | 1 4 吸收否 保留是 4 | {"1": [30, 31, 36, 37]} | True | 通过 |
| `--seed=2 --min=5` | 0 | 1 spawn 1/5 grew →37；1 pass 3 2/5 grew →30；1 pass 4 3/5 grew →36；1 pass 5 4/5 no_frontier | 无 | 1 4 吸收是 保留是 5 | {"1": [30, 31, 32, 36, 37]} | True | 通过 |
| `--seed=3` | 0 | 1 spawn 1/4 blocked；1 pass 2 1/4 blocked；1 pass 3 1/4 blocked；1 pass 4 1/4 blocked | 无 | 1 1 吸收是 保留否 2 | {} | True | {"zone_missing": 1} |
| `--seed=4 --rings=7` | 0 | 1 spawn 1/6 grew →56；1 pass 2 2/6 grew →55；1 pass 3 3/6 grew →57；1 pass 4 4/6 grew →43；2 spawn 1/6 grew →58；1 pass 5 5/6 grew →34；2 pass 5 2/6 grew →46；1 pass 6 6/6 cap；2 pass 6 3/6 grew →45；1 pass 7 6/6 cap；2 pass 7 4/6 grew →36；1 pass 8 6/6 cap；2 pass 8 5/6 grew →44；1 pass 9 6/6 cap；2 pass 9 6/6 cap | pass 5 46 [1, 2] →2 | 1 6 吸收否 保留是 6；2 6 吸收否 保留是 6 | {"1": [34, 43, 50, 55, 56, 57], "2": [36, 44, 45, 46, 52, 58]} | True | {"extract_band": 1} |
| `--seed=4 --rings=8` | 0 | 1 spawn 1/6 grew →55；2 spawn 1/6 grew →71；1 pass 2 2/6 grew →30；2 pass 2 2/6 grew →72；1 pass 3 3/6 grew →66；2 pass 3 3/6 grew →75；1 pass 4 4/6 grew →16；2 pass 4 4/6 grew →76；1 pass 5 5/6 grew →42；2 pass 5 5/6 grew →67；1 pass 6 6/6 cap；2 pass 6 6/6 cap | pass 3 67 [1, 2] →2；pass 4 67 [1, 2] →2；pass 5 67 [1, 2] →2 | 1 6 吸收否 保留是 6；2 6 吸收否 保留是 6 | {"1": [16, 30, 42, 55, 56, 66], "2": [67, 70, 71, 72, 75, 76]} | True | 通过 |
| `--seed=8 --rings=8` | 0 | 1 spawn 1/6 grew →36；1 pass 2 2/6 grew →50；2 spawn 1/6 grew →53；1 pass 3 3/6 grew →38；2 pass 3 2/6 grew →52；1 pass 4 4/6 grew →48；2 pass 4 3/6 grew →61；1 pass 5 5/6 grew →51；2 pass 5 4/6 grew →63；1 pass 6 6/6 cap；2 pass 6 5/6 grew →40；1 pass 7 6/6 cap；2 pass 7 6/6 cap | pass 4 51 [1, 2] →1；pass 5 60 [1, 2] →-1 | 1 6 吸收否 保留是 6；2 6 吸收否 保留是 6 | {"1": [36, 38, 48, 49, 50, 51], "2": [40, 52, 53, 54, 61, 63]} | True | 通过 |
| `--seed=4 --rings=7 --off` | 0 | 关 | | | {"1": [34, 43, 50, 55, 56, 57], "2": [36, 44, 45, 46, 52, 58]} | | {"extract_band": 1} |
| `--seed=x` | 2 | bad_arg | | | | | |
| `--rings=7` | 2 | bad_arg | | | | | |
