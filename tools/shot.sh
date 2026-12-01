#!/bin/bash
# usage: shot.sh Scene [setup] [duration-list ignored]
cd "$(dirname "$0")/../game"
mkdir -p /tmp/rf
timeout 120 xvfb-run -a -s "-screen 0 1280x720x24" /workspace/tools/godot/Godot_v4.3-stable_linux.x86_64 --rendering-driver opengl3 --resolution 1280x720 -- --autotest=$1 --setup=${2:-none} --shots=/tmp/rf/s 2>&1 | grep -E "ERROR|SCRIPT|at: " | grep -v "Compile Error: $" | sort | uniq -c | head -30
ls /tmp/rf | grep "_$1_"
