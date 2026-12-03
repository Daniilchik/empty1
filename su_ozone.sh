#!/usr/bin/env bash
# Обёртка для RSH: выполнить команду на DN от пользователя ozone через "sudo su - ozone",
# бинарно-безопасно (вывод .bash_profile/motd до маркера отрезается).
# usage (внутри restore_*.sh): su_ozone.sh <host> "<команда>"
#   SSH_OPTS — доп. опции ssh (по умолчанию BatchMode + таймаут), SSH_USER — логин на DN (если не текущий)
host=$1; shift; cmd="$*"
M="__RSH_BEGIN_$$_$RANDOM__"
OPTS=${SSH_OPTS:-"-o BatchMode=yes -o ConnectTimeout=10"}
[ -n "${SSH_USER:-}" ] && OPTS="$OPTS -l $SSH_USER"
tmp=$(mktemp "${WORKDIR:-/tmp}/rsh.XXXX"); trap 'rm -f "$tmp"' EXIT
printf 'printf "%%s\\n" "%s"\n%s\nexit $?\n' "$M" "$cmd" | ssh $OPTS "$host" "sudo su - ozone" > "$tmp"
rc=${PIPESTATUS[1]}
off=$(head -c 1048576 "$tmp" | grep -abo -m1 "$M" | head -1 | cut -d: -f1)
[ -z "$off" ] && { echo "rsh: маркер не найден (ssh/sudo не сработал), rc=$rc" >&2; exit 1; }
tail -c +$(( off + ${#M} + 2 )) "$tmp"
exit $rc
