#!/usr/bin/env bash
# ХОСТ ВОССТАНОВЛЕНИЯ. Запускать внутри распакованного пакета host_XX.
# usage: bash run_list.sh <ofs-цель> [N=5]
#   переменные: RSH (по умолч. ./su_ozone.sh), WORKDIR (по умолч. /tmp), K=6, CELL=1048576,
#               HOURS (по умолч. 8) — через сколько часов потоки сами остановятся (0 = без дедлайна)
set -uo pipefail
T=${1:?usage: run_list.sh <ofs-цель> [N]}; N=${2:-5}
DIR=$(cd "$(dirname "$0")" && pwd); cd "$DIR"
export RSH=${RSH:-$DIR/su_ozone.sh}; export WORKDIR=${WORKDIR:-/tmp}
K=${K:-6}; CELL=${CELL:-1048576}
HOURS=${HOURS:-8}
if [ "$HOURS" != 0 ]; then export DEADLINE=$(( $(date +%s) + HOURS*3600 )); fi
chmod +x "$DIR/su_ozone.sh" 2>/dev/null
[ -s list.tsv ] && [ -s present_all.tsv ] || { echo "нет list.tsv/present_all.tsv в $DIR"; exit 1; }
if command -v klist >/dev/null; then klist -s || { echo "нет действующего Kerberos-тикета (kinit)"; exit 1; }; fi
if pgrep -f "restore_direct.sh $DIR " >/dev/null; then echo "СТОП: в этом пакете уже идут потоки"; exit 1; fi
tot=$(wc -l < list.tsv); per=$(( (tot + N - 1) / N ))
rm -f part_*; split -l "$per" -d -a 2 list.tsv part_
for p in part_*; do
  setsid nohup bash "$DIR/restore_direct.sh" "$DIR" "$p" "$T" "$K" "$CELL" > "log_$p.txt" 2>&1 &
  echo "  поток $p: $(wc -l < "$p") файлов, pid $!"
done
echo "запущено: $tot файлов в $(ls part_* | wc -l) потоках, дедлайн: ${DEADLINE:+$(date -d @$DEADLINE '+%F %T')}. Прогресс: for f in $DIR/log_part_*; do echo \$f: \$(grep -c '^\[' \$f); done"
