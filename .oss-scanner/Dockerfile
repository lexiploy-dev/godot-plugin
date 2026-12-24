# Test image for security scanners: Godot 4 (headless) plus the repository, so the tests run
# with no network:
#   docker build -f .oss-scanner/Dockerfile -t oss-godot-plugin .
#   docker run --rm --network none oss-godot-plugin
FROM debian:bookworm-slim

ARG TARGETARCH
ENV GODOT_VERSION=4.7.2
# From https://github.com/godotengine/godot/releases/download/4.7.2-stable/SHA512-SUMS.txt
ENV GODOT_SHA512_AMD64=9aa00f7a605200940bce3027a567b782f49bd8e940dd06ae9e987bd65aee1b1467edd56ed84fcdcbdd44354bf613bdbb4e5d2913e925850368e150c59ed54c65
ENV GODOT_SHA512_ARM64=dd59918da086bd49bde2f5450b5e567ff8650cbde9abbd7b8f4ca1197ff8c609baa38834666d032deafb47099078d7822279e2a0e06e5665745468f26533e7e2

RUN apt-get update -q \
    && apt-get install -y -q --no-install-recommends ca-certificates curl unzip libfontconfig1 \
    && rm -rf /var/lib/apt/lists/*

RUN set -eu; \
    case "${TARGETARCH:-amd64}" in \
      amd64) arch=x86_64; sum="$GODOT_SHA512_AMD64" ;; \
      arm64) arch=arm64; sum="$GODOT_SHA512_ARM64" ;; \
      *) echo "unsupported arch $TARGETARCH" >&2; exit 1 ;; \
    esac; \
    zip="Godot_v${GODOT_VERSION}-stable_linux.${arch}.zip"; \
    curl -sSfL -o "/tmp/$zip" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}-stable/$zip"; \
    echo "$sum  /tmp/$zip" | sha512sum -c -; \
    unzip -q "/tmp/$zip" -d /tmp; \
    mv "/tmp/Godot_v${GODOT_VERSION}-stable_linux.${arch}" /usr/local/bin/godot; \
    rm "/tmp/$zip"; \
    godot --version

WORKDIR /src
COPY . .
# First run imports the project (creates .godot/), so the test run itself is quick.
RUN godot --headless --path . --import >/dev/null 2>&1 || true

ENV HOME=/tmp
CMD ["godot", "--headless", "--path", ".", "--script", "tests/run.gd"]
