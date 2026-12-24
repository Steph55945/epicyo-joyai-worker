#!/usr/bin/env bash
set -euo pipefail

# Download into the container's local disk using the official documented
# hf download --local-dir flow, then copy complete files to the Global Volume.
ROOT="${JOYOMNI_CKPT_ROOT:-/workspace/models}"
TMP="/tmp/joyai-model-download"
DIT_LOCAL="$TMP/JoyAI-Video-Edit"
MIMO_LOCAL="$TMP/MiMo-VL-7B-RL-2508"
mkdir -p "$ROOT" "$DIT_LOCAL" "$MIMO_LOCAL"

python -m pip install --no-cache-dir --upgrade "huggingface_hub[hf_xet]"

echo "Downloading JoyAI-Video-Edit 1.1 DiT and VAE..."
hf download jdopensource/JoyAI-Video-Edit \
  --repo-type model \
  --local-dir "$DIT_LOCAL" \
  --include "dit/joyai_video_edit_dit_1101_face++.pth" "vae/*"

echo "Downloading MiMo-VL-7B-RL-2508..."
hf download XiaomiMiMo/MiMo-VL-7B-RL-2508 \
  --repo-type model \
  --local-dir "$MIMO_LOCAL"

echo "Copying completed model files to the Global Volume..."
mkdir -p "$ROOT/JoyAI-Video-Edit/dit" "$ROOT/JoyAI-Video-Edit/vae" "$ROOT/MiMo-VL-7B-RL-2508"
cp --reflink=never "$DIT_LOCAL/dit/joyai_video_edit_dit_1101_face++.pth" \
  "$ROOT/JoyAI-Video-Edit/dit/joyai_video_edit_dit_1101_face++.pth"
cp --reflink=never "$DIT_LOCAL/vae/"* "$ROOT/JoyAI-Video-Edit/vae/"
cp -rL "$MIMO_LOCAL/." "$ROOT/MiMo-VL-7B-RL-2508/"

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

echo "JoyAI checkpoints copied to the Global Volume and basic file checks passed."
du -sh "$ROOT/JoyAI-Video-Edit" "$ROOT/MiMo-VL-7B-RL-2508"
