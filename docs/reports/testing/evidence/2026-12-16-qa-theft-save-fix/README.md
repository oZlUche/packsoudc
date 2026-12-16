# QA-Action-Ledger#settlement-17 修复证据（fix-03 r1）

- `suites.txt`：相关套件结果。
- `mutate.py` + `mutations.txt`：9 个变异（偷取不看写档、选物不看写档、不放回原池、不放回战利品、读档不先回整理页、整理完不落盘、换手判断回到旧版、战前屏选物不重开、战前屏写失败改成「偷不了」说明）都被抓到。
- `warnings.txt`：只剩基线 3 条 bake.gd。

写失败构造同检验线：在局内档 `AtomicFile.tmp_path` 建空目录。
