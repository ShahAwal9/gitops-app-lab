#!/usr/bin/env bash
# Detect and clean up kubectl port-forward processes listening on a local port.
# Usage: ./cleanup-portforward.sh [PORT]

PORT=${1:-8080}

# Prefer lsof when available
if command -v lsof >/dev/null 2>&1; then
  PIDS=$(lsof -tiTCP:${PORT} -sTCP:LISTEN 2>/dev/null)
else
  # Fallback to ss+awk
  PIDS=$(ss -ltnp 2>/dev/null | awk -v p=":${PORT}" '$4 ~ p { gsub(/.*pid=/,"",$6); gsub(/,.*$/,"",$6); print $6 }' | tr -d '"')
fi

if [ -z "$PIDS" ]; then
  echo "No listeners on port $PORT"
  exit 0
fi

echo "Found PIDs listening on port $PORT: $PIDS"
for pid in $PIDS; do
  if [ -r /proc/$pid/cmdline ]; then
    cmd=$(tr '\0' ' ' < /proc/$pid/cmdline)
  else
    cmd=$(ps -p $pid -o args= 2>/dev/null)
  fi
  if echo "$cmd" | grep -q "kubectl.*port-forward"; then
    echo "Killing kubectl port-forward PID $pid ($cmd)"
    kill $pid && echo "Killed $pid" || echo "Failed to kill $pid"
  else
    echo "PID $pid is not kubectl port-forward: $cmd"
  fi
done
exit 0
