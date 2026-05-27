# Build environment matching the FieldStation42 thin-client target:
#   Ubuntu 24.04 / glibc 2.39 / gcc 13.3 / Python 3.12 (cp312)
# We compile everything with -march=btver1 (AMD Bobcat) so the output runs on the
# x86-64-v1 target while being built on a fast modern host.
FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive
ENV LANG=C.UTF-8

# Enable deb-src + all components so we can pull Qt6's own build dependencies.
RUN set -eux; \
    f=/etc/apt/sources.list.d/ubuntu.sources; \
    sed -i -e 's/^Types: deb$/Types: deb deb-src/' \
           -e 's/^Components: .*/Components: main restricted universe multiverse/' "$f"; \
    apt-get update

# Core toolchain + Python + clang/libclang (shiboken) + patchelf (standalone wheel rpaths).
RUN set -eux; \
    apt-get install -y --no-install-recommends \
        build-essential cmake ninja-build git perl pkg-config \
        ca-certificates curl xz-utils file \
        python3 python3-dev python3-venv python3-pip \
        clang libclang-dev llvm-dev \
        patchelf \
        libxcb-cursor-dev

# All build-deps Ubuntu uses for qt6-base (xcb/fontconfig/freetype/GL/dbus/... headers).
RUN set -eux; apt-get build-dep -y qt6-base-dev

RUN rm -rf /var/lib/apt/lists/*

WORKDIR /work
CMD ["/bin/bash"]
