# qa-418 反应缩放上限类型证据

- `batch_summary.txt` + `batch_*.txt`：隔离副本（不含 .git、独立 HOME/XDG）从真实入口 `tools/import_content.gd` 批量导入，fire_poison.json 只把 effects[0].amount 加上 `"max": "abc"`。原版退出 0 并覆盖 fire_poison.tres；修复后退出 1、只报 `effects[0].amount.max`、文件哈希不变；合法原文对照退出 0、哈希不变。
- `original.txt`：放回原版导入器跑新套件，失败 20 / 51。
- `suites.txt`：新套件 51 项 + 16 个相关套件（反应、元素、导入管线、作者内容等），0 失败。
- `mutate.py` / `mutations.txt`：4 个变异全抓到（脚本会 git checkout 被改文件，修复须先提交）。
- `warnings.txt`：tools/warnings.sh 临时副本（sleep 25，未提交），共 0 条。
- `fast.txt`：快速层全量。
