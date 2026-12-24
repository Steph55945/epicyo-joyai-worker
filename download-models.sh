#!/usr/bin/env bash
set -euo pipefail

# Global Volumes are object-backed: download with normal filesystem semantics
# to the container's temporary disk, then copy completed files to the volume.
ROOT="${JOYOMNI_CKPT_ROOT:-/workspace/models}"
CACHE="${JOYOMNI_HF_CACHE:-/tmp/joyai-hf-cache}"
mkdir -p "$ROOT" "$CACHE"

python -m pip install --no-cache-dir --upgrade "huggingface_hub[hf_xet]"

DIT_SNAPSHOT="$(hf download jdopensource/JoyAI-Video-Edit \
  --repo-type model \
  --cache-dir "$CACHE" \
  --include "dit/joyai_video_edit_dit_1101_face++.pth" "vae/*")"

MIMO_SNAPSHOT="$(hf download XiaomiMiMo/MiMo-VL-7B-RL-2508 \
  --repo-type model \
  --cache-dir "$CACHE")"

# Copy complete files (not HF cache symlinks) onto the Global Volume.
mkdir -p "$ROOT/JoyAI-Video-Edit/dit" "$ROOT/JoyAI-Video-Edit/vae" "$ROOT/MiMo-VL-7B-RL-2508"
cp --reflink=never "$DIT_SNAPSHOT/dit/joyai_video_edit_dit_1101_face++.pth" \
  "$ROOT/JoyAI-Video-Edit/dit/joyai_video_edit_dit_1101_face++.pth"
cp --reflink=never "$DIT_SNAPSHOT/vae/"* "$ROOT/JoyAI-Video-Edit/vae/"
cp -rL "$MIMO_SNAPSHOT/." "$ROOT/MiMo-VL-7B-RL-2508/"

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
