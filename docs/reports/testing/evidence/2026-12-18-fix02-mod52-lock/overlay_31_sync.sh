#!/bin/bash
# scratch project = wt-m52 + temporary MOD-31 overlay from #1859 (never committed)
set -e
P=/tmp/m52/proj; mkdir -p $P; keep=$P/.godot
rm -rf $P/* ; (cd /home/user/wt-m52 && tar --exclude=.git --exclude=.godot -cf - .) | tar -xf - -C $P
cd /home/user/packsoudc
git archive 53e42e932 core/run/mod_31 tests/run/test_mod_31_ledger.gd tests/run/test_mod_31_ledger.gd.uid core/run/faith/p07_action_ledger.gd core/run/faith/p07_action_ledger.gd.uid core/run/faith/p07_action_ledger_cards.gd core/run/faith/p07_action_ledger_cards.gd.uid core/run/faith/p07_action_ledger_practice.gd core/run/faith/p07_action_ledger_practice.gd.uid | tar -x -C $P
