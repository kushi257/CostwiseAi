#!/bin/sh
set -eu

MODEL="${OLLAMA_MODEL:-qwen2.5:3b}"

# Start the Ollama API before downloading the model. The Render disk mounted
# at /root/.ollama keeps downloaded model layers across restarts and deploys.
ollama serve &
OLLAMA_PID="$!"

cleanup() {
  kill "$OLLAMA_PID" 2>/dev/null || true
}
trap cleanup INT TERM EXIT

until ollama list >/dev/null 2>&1; do
  if ! kill -0 "$OLLAMA_PID" 2>/dev/null; then
    echo "Ollama server exited before becoming ready." >&2
    exit 1
  fi
  sleep 2
done

echo "Ensuring Ollama model is available: ${MODEL}"
ollama pull "$MODEL"
echo "Ollama is ready."

wait "$OLLAMA_PID"
