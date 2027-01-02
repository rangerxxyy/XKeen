#!/bin/sh
# Lock crontab: освобождение, живой и мёртвый владелец.
root=${ROOT:-/repo}
. "$root/scripts/_xkeen/01_info/10_info_cron_lock.sh"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
xkeen_cron_lock_dir="$work/lock"
pass=0 fail=0
check() { if [ "$2" = "$3" ]; then pass=$((pass+1)); echo "OK   $1"; else fail=$((fail+1)); echo "FAIL $1: expected [$3], got [$2]"; fi; }

(_xkeen_cron_lock); check 'free lock is taken' "$?" 0
if [ ! -e "$xkeen_cron_lock_dir" ]; then released=0; else released=1; fi
check 'lock is released on exit' "$released" 0

mkdir "$xkeen_cron_lock_dir"; echo $$ > "$xkeen_cron_lock_dir/pid"
(_xkeen_cron_lock) 2>/dev/null; check 'live owner keeps the lock' "$?" 1
check 'live lock is untouched' "$(cat "$xkeen_cron_lock_dir/pid")" "$$"
rm -rf "$xkeen_cron_lock_dir"

sh -c 'exit 0' & dead=$!; wait "$dead"
mkdir "$xkeen_cron_lock_dir"; echo "$dead" > "$xkeen_cron_lock_dir/pid"
(_xkeen_cron_lock); check 'dead owner is replaced' "$?" 0
mkdir "$xkeen_cron_lock_dir"; touch -d '2000-01-01 00:00' "$xkeen_cron_lock_dir"
(_xkeen_cron_lock); check 'stale lock without pid is replaced' "$?" 0
mkdir "$xkeen_cron_lock_dir" "$xkeen_cron_lock_dir.reap"
echo "$dead" > "$xkeen_cron_lock_dir/pid"
touch -d '2000-01-01 00:00' "$xkeen_cron_lock_dir.reap"
(_xkeen_cron_lock) 2>/dev/null; check 'stale reap guard is removed' "$?" 0

eval "$(sed -n '/^update_cron_geofile_task() {$/,/^}$/p' "$root/scripts/_xkeen/02_install/07_install_register/03_register_cron.sh")"
cron_dir="$work/cron"; cron_file=root; install_dir=/opt/sbin
mkdir "$cron_dir"
printf '%s\n' '# 0 1 * * * /opt/sbin/xkeen -ux' '0 2 * * * /opt/sbin/xkeen -ux' > "$cron_dir/$cron_file"
update_cron_geofile_task
check 'commented line is preserved' "$(cat "$cron_dir/$cron_file")" '# 0 1 * * * /opt/sbin/xkeen -ux'

for fn in install_cron delete_cron_geofile; do
    src="$root/scripts/_xkeen/02_install/06_install_cron.sh"
    [ "$fn" = install_cron ] || src="$root/scripts/_xkeen/03_delete/03_delete_cron.sh"
    eval "$(sed -n "/^$fn() {\$/,/^}\$/p" "$src")"
    printf '%s\n' '#0 1 * * 1 /opt/sbin/xkeen -ug' > "$cron_dir/$cron_file"
    choice_geofile_cron_time='0 2 * * *'
    "$fn"
    check "$fn keeps compact comment" "$(head -n 1 "$cron_dir/$cron_file")" '#0 1 * * 1 /opt/sbin/xkeen -ug'
done

printf '\n=== passed: %s, failed: %s ===\n' "$pass" "$fail"
[ "$fail" -eq 0 ]
