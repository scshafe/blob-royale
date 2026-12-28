# syntax=docker/dockerfile:1

# canonical: linux_runtime_image -- minimal shipped userspace, separate from build/test tooling.
FROM --platform=linux/amd64 ubuntu@sha256:019e8eb29a85e74d64925745884f2ec79aa27e3feab36353d24656f4d6b89467

ARG DEBIAN_FRONTEND=noninteractive
ARG UBUNTU_SNAPSHOT=20261227T000000Z
ARG BLOB_ROYALE_RELEASE_ID

LABEL org.opencontainers.image.title="Blob Royale server" \
      org.opencontainers.image.description="Read-only deterministic simulation server" \
      org.opencontainers.image.version="${BLOB_ROYALE_RELEASE_ID}"

# apt and libapt-pkg6.0t64 come from the base image at vulnerable 2.8.3 (CVE-2026-109518, High)
# and are pinned to the fix explicitly; the rest is the runtime closure at the versions this
# snapshot carries, including the libc6 fix for CVE-2026-136270 (High).
RUN sed -i -E \
      "s#http://(archive|security).ubuntu.com/ubuntu/#https://snapshot.ubuntu.com/ubuntu/${UBUNTU_SNAPSHOT}/#" \
      /etc/apt/sources.list.d/ubuntu.sources \
    && apt-get -o Acquire::Retries=10 -o Acquire::http::Timeout=60 -o Acquire::https::Timeout=60 -o APT::Update::Error-Mode=any -o Acquire::https::Verify-Peer=false update \
    && apt-get -o Acquire::Retries=10 -o Acquire::http::Timeout=60 -o Acquire::https::Timeout=60 -o Acquire::https::Verify-Peer=false install -y --no-install-recommends \
      ca-certificates=20261130ubuntu0.24.04.1 \
    && apt-get -o Acquire::Retries=10 -o Acquire::http::Timeout=60 -o Acquire::https::Timeout=60 -o APT::Update::Error-Mode=any update \
    && apt-get -o Acquire::Retries=10 -o Acquire::http::Timeout=60 -o Acquire::https::Timeout=60 install -y --no-install-recommends \
      apt=2.8.4ubuntu0.1 \
      libapt-pkg6.0t64=2.8.4ubuntu0.1 \
      login=1:4.13+dfsg1-4ubuntu3.4 \
      passwd=1:4.13+dfsg1-4ubuntu3.4 \
      libc6=2.39-0ubuntu8.14 \
      libgcc-s1=14.2.0-4ubuntu2~24.04.2 \
      libstdc++6=14.2.0-4ubuntu2~24.04.2 \
      libboost-json1.83.0=1.83.0-2.1ubuntu3.3 \
      libssl3t64=3.0.13-0ubuntu3.18 \
      openssl=3.0.13-0ubuntu3.18 \
    && rm -rf /var/lib/apt/lists/*

RUN test -n "${BLOB_ROYALE_RELEASE_ID}"

# Release assembly makes every project file non-writable. The image deliberately owns them as
# root, while the process runs as an unprivileged numeric identity with no write path into them.
COPY --chown=0:0 blob-royale /usr/local/bin/blob-royale
COPY --chown=0:0 examples /usr/share/blob-royale/examples
COPY --chown=0:0 legal /usr/share/blob-royale/legal

USER 65532:65532
EXPOSE 8000/tcp

ENTRYPOINT ["/usr/local/bin/blob-royale"]
