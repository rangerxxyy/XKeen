#!/bin/sh
# Замок нельзя создать: код 2 (ошибка), а не 1 (занято).
root=${ROOT:-/repo}
file="$root/scripts/_xkeen/04_tools/08_tools_balancer/01_balancer_core.sh"
eval "$(awk '/^sb_lock_acquire\(\) \{/,/^}/' "$file")"
work=$(mktemp -d); trap 'rm -rf "$work"' EXIT
sb_pin_file="$work/pin"
# Стаб вместо chmod: тесты в CI идут от root, права ему не помеха.
mkdir() { [ "$1" = -p ]; }
sleep() { :; }
sb_lock_acquire
rc=$?
unset -f mkdir
if [ "$rc" -eq 2 ]; then echo 'OK   unwritable lock directory returns 2'; else echo "FAIL expected 2, got $rc"; exit 1; fi
