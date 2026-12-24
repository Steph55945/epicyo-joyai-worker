#!/usr/bin/env bash
set -euo pipefail
export JOYOMNI_HOST="${JOYOMNI_HOST:-0.0.0.0}"
export JOYOMNI_PORT="${JOYOMNI_PORT:-8080}"
if [[ "${1:-}" == "download" ]]; then
  export JOYOMNI_CKPT_ROOT="${JOYOMNI_CKPT_ROOT:-/workspace/models}"
else
  export JOYOMNI_CKPT_ROOT="${JOYOMNI_CKPT_ROOT:-/models}"
fi
export JOYOMNI_PE_BACKEND="${JOYOMNI_PE_BACKEND:-none}"
export JOYOMNI_LOW_VRAM="${JOYOMNI_LOW_VRAM:-0}"
export JOYOMNI_FP8_IMG=0
export JOYOMNI_FP8_TXT=0
export JOYOMNI_FA4_ATTN="${JOYOMNI_FA4_ATTN:-0}"
export JOYOMNI_SAGE_ATTN="${JOYOMNI_SAGE_ATTN:-0}"
export JOYOMNI_CONDA_ENV=joyai-video-edit
export JOYOMNI_CONDA_SH=/opt/conda/etc/profile.d/conda.sh
export PYTHONUNBUFFERED=1

if [[ "${1:-}" == "download" ]]; then
  exec bash /usr/local/bin/epicyo-joyai-download-models
fi

DIT="${JOYOMNI_DIT_CKPT:-$JOYOMNI_CKPT_ROOT/JoyAI-Video-Edit/dit/joyai_video_edit_dit_1101_face++.pth}"
VAE="${JOYOMNI_VAE_CKPT:-$JOYOMNI_CKPT_ROOT/JoyAI-Video-Edit/vae}"
TEXT="${JOYOMNI_TEXT_ENCODER_CKPT:-$JOYOMNI_CKPT_ROOT/MiMo-VL-7B-RL-2508}"
for required in "$DIT" "$VAE/config.json" "$VAE/diffusion_pytorch_model.safetensors"; do
  if [ ! -e "$required" ]; then echo "ERROR: required JoyAI checkpoint is missing: $required" >&2; exit 20; fi
done
if [ ! -d "$TEXT" ]; then echo "ERROR: required MiMo-VL text/vision checkpoint directory is missing: $TEXT" >&2; exit 21; fi
echo "Starting official JoyAI streaming server."
echo "Low-VRAM CPU staging: ${JOYOMNI_LOW_VRAM} (disabled by default to avoid exceeding the Pod host-RAM limit during DiT construction)."
echo "FP8 image/text quantization: ${JOYOMNI_FP8_IMG}/${JOYOMNI_FP8_TXT}"
echo "Checkpoint root: $JOYOMNI_CKPT_ROOT"
echo "Resolution/FPS: ${JOYOMNI_WIDTH:-840}x${JOYOMNI_HEIGHT:-480} @ ${JOYOMNI_FPS:-24}"
exec bash ./run_server.sh
