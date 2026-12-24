# Portable Epic Yo worker built on the official JoyAI deployment stack.
# CUDA 12.8 toolchain; joyomni_ops selects supported GPU architectures automatically.
FROM nvidia/cuda:12.8.1-devel-ubuntu24.04

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    CONDA_DIR=/opt/conda \
    JOYOMNI_HOST=0.0.0.0 \
    JOYOMNI_PORT=8080 \
    JOYOMNI_LOW_VRAM=1 \
    JOYOMNI_PE_BACKEND=none \
    JOYOMNI_FP8_IMG=0 \
    JOYOMNI_FP8_TXT=0 \
    JOYOMNI_FP8_FAST_ACCUM=0 \
    JOYOMNI_FA4_ATTN=0 \
    JOYOMNI_SAGE_ATTN=0 \
    JOYOMNI_CKPT_ROOT=/models

RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates curl git git-lfs build-essential cmake ninja-build \
    ffmpeg libglib2.0-0 libsm6 libxext6 libxrender1 \
    && rm -rf /var/lib/apt/lists/*

RUN curl -L --fail -o /tmp/miniforge.sh \
    https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-Linux-x86_64.sh \
    && bash /tmp/miniforge.sh -b -p ${CONDA_DIR} \
    && rm /tmp/miniforge.sh
ENV PATH=/opt/conda/bin:$PATH

ARG JOYAI_REPO=https://github.com/jd-opensource/JoyAI-Video-Edit.git
ARG JOYAI_REF=main
RUN git clone --depth 1 --branch ${JOYAI_REF} ${JOYAI_REPO} /opt/JoyAI-Video-Edit

WORKDIR /opt/JoyAI-Video-Edit
RUN conda create -y -n joyai-video-edit python=3.10 pip setuptools wheel \
    && conda run -n joyai-video-edit python -m pip install --upgrade pip setuptools wheel \
    && conda run -n joyai-video-edit python -m pip install -r deploy/requirements.txt

# Portable baseline: build JoyAI's three lightweight fused CUDA ops only.
# Excludes the large CUTLASS FP8 GEMM and optional SageAttention backend.
# The official setup.py auto-selects GPU architectures from the CUDA toolchain.
RUN JOYOMNI_OPS_NO_FP8=1 MAX_JOBS=1 CMAKE_BUILD_PARALLEL_LEVEL=1 \
    conda run -n joyai-video-edit python -m pip install --no-build-isolation ./deploy/joyomni_ops

COPY start.sh /usr/local/bin/epicyo-joyai-start
RUN chmod +x /usr/local/bin/epicyo-joyai-start

WORKDIR /opt/JoyAI-Video-Edit/deploy
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/epicyo-joyai-start"]
