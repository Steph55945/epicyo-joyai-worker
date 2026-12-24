# Epic Yo JoyAI Worker

This repository builds a dedicated container around the **official**
[JoyAI-Video-Edit](https://github.com/jd-opensource/JoyAI-Video-Edit)
streaming implementation. It does not reimplement the model.

## Published container

The portable baseline image is published to GHCR:

- `ghcr.io/steph55945/epicyo-joyai-worker:joyai-1.1`
- `ghcr.io/steph55945/epicyo-joyai-worker:sha-6c538b9`

The image build completed successfully in GitHub Actions. This confirms the
container build and registry push; it does **not** yet confirm model loading,
GPU compatibility, or live inference.

## Runtime requirements

- The image installs the official serving dependencies and builds
  `joyomni_ops` in documented no-FP8 mode.
- Model weights are **not** included in the image. The recommended storage is
  a RunPod Global Volume mounted at `/workspace`; the downloader stages Hugging
  Face files on the Pod's temporary disk, then copies completed files to the
  Global Volume. Allow at least 60 GiB of temporary disk for staging. Global
  Volumes are object-backed, so do not install software or build environments
  on them.
- Required weights: JoyAI 1.1 DiT checkpoint, JoyAI VAE config/weights, and
  MiMo-VL-7B-RL-2508 text/vision checkpoint.
- Default runtime: 840x480 at 24 FPS, low-VRAM mode, prompt enhancement disabled.
- Optional face/person ONNX detectors are not required for initial inference.
- Qwen prompt-enhancement weights are not needed because
  `JOYOMNI_PE_BACKEND=none`.
- Keep the model volume separate from the container image so model downloads
  survive container replacement.

## Download model checkpoints

After attaching the Global Volume (normally mounted at `/workspace` when it is
attached by itself), run:

```bash
JOYOMNI_CKPT_ROOT=/workspace/models bash download-models.sh
```

If RunPod assigns a different mount path, set `JOYOMNI_CKPT_ROOT` to that
volume's `models` directory. The script uses `/tmp/joyai-hf-cache` for its
local staging cache; this stays on the Pod's temporary disk, not the Global
Volume.

The script downloads only the required JoyAI 1.1 DiT + VAE and MiMo-VL files,
resumes through the Hugging Face download client, and checks that the expected
files exist. It intentionally skips old DiT versions, optional ONNX detectors,
and the optional Qwen prompt-enhancement model.

Official source: [JoyAI deployment guide](https://github.com/jd-opensource/JoyAI-Video-Edit/blob/main/DEPLOYMENT.md#3-fetch-the-weights).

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

The official JoyAI web client is served at `http://localhost:8080/`; the
streaming WebSocket endpoint is `/ws`.

## Epic Yo gateway

The browser must not receive `EPICYO_API_SECRET`. Epic Yo should authenticate
with its backend, which proxies the official JoyAI WebSocket and enforces
session authorization, limits, and cleanup. This worker does not claim to
provide Epic Yo authentication until that gateway is implemented and tested.

## Protected resources

This repository is separate from the InSwapper recovery repository. No RunPod
pod, volume, deployment, or GPU rental is changed by building this source repo.
