#!/bin/sh
log=$(mktemp)
"$@" >"$log" 2>&1
status=$?
grep -vE "^Godot Engine|^$" "$log"
if grep -qE "SCRIPT ERROR|^ERROR:|Parse Error" "$log"; then
	echo "falhou: erro de script na saída"
	status=1
fi
rm -f "$log"
exit $status
