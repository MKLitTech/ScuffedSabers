#!/bin/bash
# Runs the game's tests with the Godot editor (4.6.3). The full play-through takes a few minutes.
cd "$(dirname "$0")"
godot --headless --import > /dev/null 2>&1
godot --headless --script tests/load_all.gd   2>&1 | grep -E "^OK|^FAIL|LOAD FAIL"
godot --headless --script tests/test_chart.gd 2>&1 | grep -E "^PASS|^FAIL|FAILS"
godot --headless --script tests/test_flow.gd  2>&1 | grep -E "^PASS|^FAIL|FAILS"
