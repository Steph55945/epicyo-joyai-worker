# Epic Yo JoyAI Worker

This repository builds a dedicated container around the **official**
[JoyAI-Video-Edit](https://github.com/jd-opensource/JoyAI-Video-Edit)
streaming implementation. It does not reimplement the model.

## Runtime requirements

- The image installs the official serving dependencies and builds
  `joyomni_ops` in documented no-FP8 mode.
- Model weights are **not** included in the image. Mount them at `/models`.
- Required weights: JoyAI DiT checkpoint, JoyAI VAE config/weights, and
  MiMo-VL-7B-RL-2508 text/vision checkpoint.
- Default runtime: 840x480 at 24 FPS, low-VRAM mode, prompt enhancement disabled.
- Optional face/person ONNX detectors are not required for initial inference.
- This is not a verified deployment until the image builds on the target NVIDIA
  GPU, all checkpoints are mounted, and a real streaming session returns edited frames.

## Build

```bash
docker build -t epicyo-joyai:dev .
```

## Run after mounting checkpoints

```bash
docker run --gpus all --rm -p 8080:8080 \
  -v /path/to/joyai-checkpoints:/models:ro \
  epicyo-joyai:dev
```

The official JoyAI web client is served at `http://localhost:8080/`;
the streaming WebSocket endpoint is `/ws`.

## Epic Yo gateway

The browser must not receive `EPICYO_API_SECRET`. Epic Yo should authenticate
with its backend, which proxies the official JoyAI WebSocket and enforces
session authorization, limits, and cleanup. This worker does not claim to
provide Epic Yo authentication until that gateway is implemented and tested.

## Protected resources

This repository is separate from the InSwapper recovery repository. No RunPod
pod, volume, deployment, or GPU rental is changed by building this source repo.
