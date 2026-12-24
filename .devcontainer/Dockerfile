FROM debian:bookworm-slim@sha256:88200866dfff7ea7f5cbcb6ec7c8a701889efe6fe859fe64d6990e4b07ea4171

ARG BUN_VERSION=1.5.0
ARG OPENCODE_V1_VERSION=1.18.31
ARG TARGETARCH

RUN rm -f /etc/apt/sources.list.d/debian.sources \
  && printf '%s\n' \
    'deb [check-valid-until=no] http://snapshot.debian.org/archive/debian/20260301T000000Z bookworm main' \
    'deb [check-valid-until=no] http://snapshot.debian.org/archive/debian-security/20260301T000000Z bookworm-security main' \
    > /etc/apt/sources.list \
  && apt-get update \
  && apt-get install --yes --no-install-recommends ca-certificates \
  && printf '%s\n' \
    'deb [check-valid-until=no] https://snapshot.debian.org/archive/debian/20260301T000000Z bookworm main' \
    'deb [check-valid-until=no] https://snapshot.debian.org/archive/debian-security/20260301T000000Z bookworm-security main' \
    > /etc/apt/sources.list \
  && apt-get update \
  && apt-get install --yes --no-install-recommends curl git tar unzip \
  && rm -rf /var/lib/apt/lists/*

RUN case "$TARGETARCH" in \
    amd64) bun_arch=x64; bun_sha256=a88270d43012c3dd0bf41f1977af753851c383b179c889ae1dba822c43533b8e ;; \
    arm64) bun_arch=aarch64; bun_sha256=24f0230bcb70747cf48920197a22ba4e057d67636381a3a764b6a77f7062f159 ;; \
    *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
  esac \
  && curl --fail --silent --show-error --location \
    "https://github.com/oven-sh/bun/releases/download/bun-v${BUN_VERSION}/bun-linux-${bun_arch}.zip" \
    --output /tmp/bun.zip \
  && echo "${bun_sha256}  /tmp/bun.zip" | sha256sum --check \
  && unzip /tmp/bun.zip -d /tmp \
  && install --mode=0755 "/tmp/bun-linux-${bun_arch}/bun" /usr/local/bin/bun \
  && rm -rf /tmp/bun.zip "/tmp/bun-linux-${bun_arch}"

WORKDIR /opt/opencode-v2

COPY package.json bun.lock ./

RUN bun install --frozen-lockfile \
  && bun pm trust @opencode/cli

RUN case "$TARGETARCH" in \
    amd64) opencode_arch=x64; opencode_sha256=e9312be75ed803b7415fc2aeabda1f4fe938912a39673762dc0c38c0e11ebde4 ;; \
    arm64) opencode_arch=arm64; opencode_sha256=d4e332f46b227448582c0d9fc75f6f826dfe95c9f751bc2011fc4d937a042be6 ;; \
    *) echo "Unsupported architecture: $TARGETARCH" >&2; exit 1 ;; \
  esac \
  && curl --fail --silent --show-error --location \
    "https://github.com/anomalyco/opencode/releases/download/v${OPENCODE_V1_VERSION}/opencode-linux-${opencode_arch}.tar.gz" \
    --output /tmp/opencode.tar.gz \
  && echo "${opencode_sha256}  /tmp/opencode.tar.gz" | sha256sum --check \
  && tar --extract --gzip --file /tmp/opencode.tar.gz --directory /tmp \
  && install --directory /root/.opencode/bin \
  && install --mode=0755 /tmp/opencode /root/.opencode/bin/opencode \
  && rm -f /tmp/opencode /tmp/opencode.tar.gz

ENV PATH="/opt/opencode-v2/node_modules/.bin:/root/.opencode/bin:${PATH}"
