#!/usr/bin/env bash
set -euo pipefail

# Download only the checkpoints required by the Epic Yo JoyAI worker.
# Qwen prompt-enhancement weights are intentionally omitted because this
# worker runs with JOYOMNI_PE_BACKEND=none.
ROOT="${JOYOMNI_CKPT_ROOT:-/models}"
mkdir -p "$ROOT"

# The required DiT + VAE + MiMo files are large. Refuse to start when the
# persistent volume is clearly undersized, avoiding a predictable partial fill.
AVAILABLE_KIB="$(df -Pk "$ROOT" | awk 'NR==2 {print $4}')"
REQUIRED_KIB="$((60 * 1024 * 1024))"
if [[ -z "$AVAILABLE_KIB" || "$AVAILABLE_KIB" -lt "$REQUIRED_KIB" ]]; then
  echo "ERROR: at least 60 GiB free is required on the model volume." >&2
  df -h "$ROOT" >&2
  exit 2
fi

python -m pip install --no-cache-dir --upgrade "huggingface_hub[hf_xet]"

hf download jdopensource/JoyAI-Video-Edit \
  --repo-type model \
  --local-dir "$ROOT/JoyAI-Video-Edit" \
  --include "dit/joyai_video_edit_dit_1101_face++.pth" "vae/*"

hf download XiaomiMiMo/MiMo-VL-7B-RL-2508 \
  --repo-type model \
  --local-dir "$ROOT/MiMo-VL-7B-RL-2508"

required=(
  "$ROOT/JoyAI-Video-Edit/dit/joyai_video_edit_dit_1101_face++.pth"
  "$ROOT/JoyAI-Video-Edit/vae/config.json"
  "$ROOT/JoyAI-Video-Edit/vae/diffusion_pytorch_model.safetensors"
  "$ROOT/MiMo-VL-7B-RL-2508/config.json"
)
for file in "${required[@]}"; do
  if [[ ! -s "$file" ]]; then
    echo "ERROR: checkpoint file missing or empty: $file" >&2
    exit 1
  fi
done

if ! find "$ROOT/MiMo-VL-7B-RL-2508" -maxdepth 1 -type f \
  \( -name '*.safetensors' -o -name '*.bin' \) -print -quit | grep -q .; then
  echo "ERROR: MiMo-VL weight shards were not found in $ROOT/MiMo-VL-7B-RL-2508" >&2
  exit 1
fi

echo "JoyAI checkpoints downloaded and basic file checks passed."
du -sh "$ROOT/JoyAI-Video-Edit" "$ROOT/MiMo-VL-7B-RL-2508"
