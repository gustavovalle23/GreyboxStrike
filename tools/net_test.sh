#!/bin/sh
godot="$1"
port="${PORT:-24631}"
speed="${SPEED:-4}"
tools/checked.sh "$godot" --headless --path . -- --host --port="$port" --name=Host --autostart=1 --speed="$speed" --net-test &
host=$!
sleep 0.3
tools/checked.sh "$godot" --headless --path . -- --join=127.0.0.1:"$port" --name=Cliente --speed="$speed" --net-test &
client=$!
wait $client
client_status=$?
wait $host
host_status=$?
if [ $client_status -ne 0 ] || [ $host_status -ne 0 ]; then
	echo "rede: falhou"
	exit 1
fi
echo "rede: ok"
