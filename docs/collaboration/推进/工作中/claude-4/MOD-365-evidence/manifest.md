
# MOD-365 清单与行回读

## 同输入开两次（第二次配置键序倒过来）

| 分组 | 键 | 第一次 | 第二次 |
| --- | --- | --- | --- |
| 每次生成 | experiment_id | `exp-1a28b94c066-8f7e9b10` | `exp-1a28b94c066-ed5a45c8` |
| 每次生成 | started_at | `2026-12-18T23:55:11Z` | `2026-12-18T23:55:11Z` |
| 环境 | build_id | `ver:0.1.0` | `ver:0.1.0` |
| 环境 | engine_version | `4.7.1-stable (official) a13da4feb` | `4.7.1-stable (official) a13da4feb` |
| 可复现 | schema_version | `1` | `1` |
| 可复现 | source | `synthetic` | `synthetic` |
| 可复现 | content_hash | `8828008f78ab88e5` | `8828008f78ab88e5` |
| 可复现 | suite_hash | `4ec829655e3149ba` | `4ec829655e3149ba` |
| 可复现 | seed_manifest | `seeds.json` | `seeds.json` |
| 可复现 | config | `{"fights":4,"mode":"fixed","nest":{"k":1}}` | `{"fights":4,"mode":"fixed","nest":{"k":1}}` |

不同的键：{"env":[],"extra":[],"per_run":["experiment_id"],"repro":[]}

## 五类来源各一行 + 五类外一行 + 旧行，清单来源 = synthetic

分列：{"author":1,"auto":1,"human":1,"none":1,"other":{"playtest":1},"synthetic":1,"test":1}

| 位置 | 不一致 | 值 |
| --- | --- | --- |
| row 1 | source_mismatch | human |
| row 2 | source_mismatch | author |
| row 3 | source_mismatch | auto |
| row 5 | source_mismatch | test |
| row 6 | source_unknown | playtest |
| row 6 | source_mismatch | playtest |
| row 7 | old_row |  |
| row 7 | no_source |  |
| row 7 | no_build |  |

存读漂移（规范摘要 写前→读回）：{"config":["786e9eccf4804486","10e854746def6e7a"],"schema_version":["6b86b273ff34fce1","d0ff5974b6aa52cf"]}

## 内容摘要

| 情形 | 原摘要 | 相对路径另算 |
| --- | --- | --- |
| 同内容 目录 1 | `7c73ed41406c0fa6` | `e3783d6227ed7d49` |
| 同内容 目录 2 | `99e32274ed2a086b` | `e3783d6227ed7d49` |
| 空目录（empty） | `` | |
| 缺目录（missing） | `` | |
| 同目录给两次 | `e4dc7e6d28749c09` | |
| ab="c" 对 abc="" | `50e4fd7384ad4818` / `50e4fd7384ad4818` | |
