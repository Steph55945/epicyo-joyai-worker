# JoyAI-Video-Edit Deployment Reference

Official project:
https://github.com/jd-opensource/JoyAI-Video-Edit

Official deployment guide:
https://github.com/jd-opensource/JoyAI-Video-Edit/blob/main/DEPLOYMENT.md

## Official server architecture

- FastAPI and WebSocket streaming.
- Server entry point:
  deploy/xvideo/serving/serve_joyomni_streaming.py
- Launcher:
  deploy/run_server.sh
- Default port: 8080.
- Default output: 840x480 at 24 FPS.

## Required model components

- JoyAI-Video-Edit DiT checkpoint.
- xVAE video decoder.
- MiMo-VL-7B text/vision encoder.
- CUDA kernels and GPU-specific attention dependencies.

## Epic Yo integration goals

- Accept authenticated Epic Yo streaming sessions.
- Receive live video frames.
- Pass reference images and editing instructions to JoyAI.
- Return transformed frames through WebSocket.
- Handle connection errors and session termination.
- Never report a successful transformation before receiving actual output.

## Important

This repository is an independent worker.
Do not modify the existing Epic Yo recovery repository or RunPod deployment.

Model weights and CUDA dependencies must be installed separately.
