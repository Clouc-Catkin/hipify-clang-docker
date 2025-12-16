# syntax=docker/dockerfile:1

ARG BASE_IMAGE=nvidia/cuda:11.8.0-cudnn8-devel-ubuntu22.04

FROM ${BASE_IMAGE} AS builder

ARG DEBIAN_FRONTEND=noninteractive
ARG LLVM_TAG=llvmorg-15.0.7
ARG LLVM_INSTALL_PREFIX=/opt/llvm
ARG HIPIFY_INSTALL_PREFIX=/opt/hipify

# Some environments/builders can end up with a missing or non-writable /tmp.
# apt uses /tmp for transient config (apt-key/gpg), so ensure it is usable.
RUN mkdir -p /tmp && chmod 1777 /tmp

RUN apt-get update \
 && apt-get install -y --no-install-recommends --no-upgrade \
    git \
    build-essential \
    cmake \
    ninja-build \
    python3 \
    zlib1g-dev \
    libtinfo-dev \
    libxml2-dev \
    libedit-dev \
    libzstd-dev \
    liblzma-dev \
 && rm -rf /var/lib/apt/lists/*

WORKDIR /opt/src

# Build LLVM+Clang from source to avoid distro LLVM version mismatch with CUDA 11.8.
RUN git clone --depth 1 --branch ${LLVM_TAG} https://github.com/llvm/llvm-project.git

RUN cmake -S /opt/src/llvm-project/llvm -B /opt/build/llvm -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=${LLVM_INSTALL_PREFIX} \
      -DLLVM_ENABLE_PROJECTS=clang \
      -DLLVM_TARGETS_TO_BUILD="X86;NVPTX" \
      -DLLVM_INCLUDE_TESTS=OFF \
      -DCLANG_INCLUDE_TESTS=OFF

RUN cmake --build /opt/build/llvm --target install

# Build HIPIFY (hipify-clang)
WORKDIR /opt/src/hipify
COPY . /opt/src/hipify

RUN cmake -S /opt/src/hipify -B /opt/build/hipify -G Ninja \
      -DCMAKE_BUILD_TYPE=Release \
      -DCMAKE_INSTALL_PREFIX=${HIPIFY_INSTALL_PREFIX} \
      -DCMAKE_PREFIX_PATH=${LLVM_INSTALL_PREFIX}

RUN cmake --build /opt/build/hipify --target install


FROM ${BASE_IMAGE} AS runtime

ARG DEBIAN_FRONTEND=noninteractive
ARG LLVM_INSTALL_PREFIX=/opt/llvm
ARG HIPIFY_INSTALL_PREFIX=/opt/hipify

RUN mkdir -p /tmp && chmod 1777 /tmp

RUN apt-get update \
 && apt-get install -y --no-install-recommends --no-upgrade \
    libtinfo6 \
    zlib1g \
    libxml2 \
    libedit2 \
    libzstd1 \
    liblzma5 \
 && rm -rf /var/lib/apt/lists/*

COPY --from=builder ${LLVM_INSTALL_PREFIX} ${LLVM_INSTALL_PREFIX}
COPY --from=builder ${HIPIFY_INSTALL_PREFIX} ${HIPIFY_INSTALL_PREFIX}

ENV PATH="${HIPIFY_INSTALL_PREFIX}/bin:${LLVM_INSTALL_PREFIX}/bin:${PATH}"
ENV LD_LIBRARY_PATH="${LLVM_INSTALL_PREFIX}/lib:${LD_LIBRARY_PATH}"

WORKDIR /work
CMD ["bash"]
