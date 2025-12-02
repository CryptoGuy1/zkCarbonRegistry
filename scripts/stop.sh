#!/bin/bash

# zkCarbon Stop Script
# Stops all running components

set -e

echo "🛑 Stopping zkCarbon System..."

# Check if PID file exists
if [ ! -f ".pids" ]; then
    echo "No running services found (no .pids file)"
    exit 0
fi

# Read PIDs and kill processes
while read pid; do
    if ps -p $pid > /dev/null 2>&1; then
        echo "  Stopping process $pid..."
        kill $pid
    else
        echo "  Process $pid not running"
    fi
done < .pids

# Clean up
rm -f .pids

echo "✓ All services stopped"
