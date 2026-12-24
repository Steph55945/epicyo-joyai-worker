# Epic Yo worker built on the official JoyAI deployment stack.
# Target: NVIDIA RTX 5090 (Blackwell sm_120), CUDA 12.8, Python 3.10.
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
    JOYOMNI_FP8_IMG=1 \
    JOYOMNI_FP8_TXT=1 \
    JOYOMNI_FP8_FAST_ACCUM=1 \
    JOYOMNI_FA4_ATTN=0 \
    JOYOMNI_SAGE_ATTN=1 \
    JOYOMNI_CKPT_ROOT=/models \
    TORCH_CUDA_ARCH_LIST=12.0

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

# Compile one CUDA translation unit at a time to fit hosted-runner memory.
RUN git clone https://github.com/NVIDIA/cutlass.git deploy/tmp/cutlass \
    && git -C deploy/tmp/cutlass checkout dcf215af \
    && JOYOMNI_OPS_CUDA_ARCHS=120a \
       JOYOMNI_OPS_CUTLASS_DIR=/opt/JoyAI-Video-Edit/deploy/tmp/cutlass \
       MAX_JOBS=1 CMAKE_BUILD_PARALLEL_LEVEL=1 \
       conda run -n joyai-video-edit python -m pip install --no-build-isolation ./deploy/joyomni_ops

# Build the RTX 5090 INT8 attention backend with the official streaming patch.
RUN git clone https://github.com/thu-ml/SageAttention.git deploy/tmp/SageAttention \
    && git -C deploy/tmp/SageAttention checkout d1a57a546c3d395b1ffcbeecc66d81db76f3b4b5 \
    && cd deploy/tmp/SageAttention \
    && git apply ../../sageattention-cudagraph-stream.patch \
    && TORCH_CUDA_ARCH_LIST=12.0 NVCC_APPEND_FLAGS="--threads 2" MAX_JOBS=1 CMAKE_BUILD_PARALLEL_LEVEL=1 \
       /opt/conda/envs/joyai-video-edit/bin/python setup.py install \
    && cd /opt/JoyAI-Video-Edit

COPY start.sh /usr/local/bin/epicyo-joyai-start
RUN chmod +x /usr/local/bin/epicyo-joyai-start

WORKDIR /opt/JoyAI-Video-Edit/deploy
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/epicyo-joyai-start"]
