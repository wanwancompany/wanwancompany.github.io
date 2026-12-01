#!/bin/bash
cd "$(dirname "$0")/../game"
timeout 120 /workspace/tools/godot/Godot_v4.3-stable_linux.x86_64 --headless --editor --quit 2>&1 | grep -E "ERROR|at: GDScript" | grep -v "Compile Error: $" | head -30
