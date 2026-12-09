# A browser layer for an agent image: headless Chromium, Node and Playwright.
# `FROM base` is bound by docker-bake.hcl to an image whose user is uid 65532,
# whose HOME is on the volume that survives a suspend, and that has curl,
# unzip and xz-utils.
#
# Chromium is Chrome for Testing's chrome-headless-shell, the build this
# Playwright version would download itself, so the two versions move together.
FROM base

ARG CHROME_VERSION=159.0.8154.6
ARG CHROME_AMD64_SHA256=77a6442fd3c8acd3bef9e1067fc26f5ef464277d22f0e8cb58dc3e4077a3e458
ARG CHROME_ARM64_SHA256=e1262e9f4f244c441dcb54aa0e9abe4cf7b266ab02dc666fd975bd55aba9b3dc
ARG NODE_VERSION=26.13.1
ARG NODE_AMD64_SHA256=5c063e46bab0fbc1c17cc445d7ff129cbdcd0471be6ed83b6ab864f8143bc864
ARG NODE_ARM64_SHA256=89e1853138db51e8b82d3e98ba9c0d3f2956a28e5e55ea1b7e12d25aae92d5dd
ARG PLAYWRIGHT_VERSION=1.65.1
ARG TARGETARCH

USER root

# Playwright's list for Chromium on Ubuntu 24.04, one font family, certutil
# (libnss3-tools) for trust-egress-ca, and libatomic1, which Node links.
RUN apt-get update && apt-get install -y --no-install-recommends \
        fonts-liberation libasound2t64 libatk-bridge2.0-0t64 libatk1.0-0t64 libatomic1 libatspi2.0-0t64 libcairo2 \
        libcups2t64 libdbus-1-3 libdrm2 libgbm1 libglib2.0-0t64 libnspr4 libnss3 libnss3-tools libpango-1.0-0 \
        libx11-6 libxcb1 libxcomposite1 libxdamage1 libxext6 libxfixes3 libxkbcommon0 libxrandr2 \
    && rm -rf /var/lib/apt/lists/*

RUN case "${TARGETARCH}" in \
        amd64) arch=linux64; checksum="${CHROME_AMD64_SHA256}" ;; \
        arm64) arch=linux-arm64; checksum="${CHROME_ARM64_SHA256}" ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && cd /tmp \
    && curl -fsSL -o chrome.zip "https://cdn.playwright.dev/builds/cft/${CHROME_VERSION}/${arch}/chrome-headless-shell-${arch}.zip" \
    && echo "${checksum}  chrome.zip" | sha256sum -c - \
    && unzip -q chrome.zip -d /opt \
    && mv "/opt/chrome-headless-shell-${arch}" /opt/chrome-headless-shell \
    && rm chrome.zip \
    && ln -s /opt/chrome-headless-shell/chrome-headless-shell /usr/local/bin/chrome-headless-shell

RUN case "${TARGETARCH}" in \
        amd64) arch=x64; checksum="${NODE_AMD64_SHA256}" ;; \
        arm64) arch=arm64; checksum="${NODE_ARM64_SHA256}" ;; \
        *) echo "unsupported architecture: ${TARGETARCH}" >&2; exit 1 ;; \
    esac \
    && cd /tmp \
    && curl -fsSL -o node.tar.xz "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-${arch}.tar.xz" \
    && echo "${checksum}  node.tar.xz" | sha256sum -c - \
    && mkdir /opt/node && tar -xJf node.tar.xz --strip-components=1 -C /opt/node \
    && rm node.tar.xz \
    && ln -s /opt/node/bin/node /opt/node/bin/npm /opt/node/bin/npx /usr/local/bin/

# Playwright outside any project: `require("playwright")` works from any
# directory through NODE_PATH; an `import` does not. Its browser directory
# points at the Chromium above, so it downloads nothing, and the last line
# fails the build if Playwright does not find it. npm's cache goes to /tmp so
# that nothing owned by root is left in the home.
ENV PLAYWRIGHT_BROWSERS_PATH=/opt/playwright/browsers \
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1 \
    NODE_PATH=/opt/playwright/node_modules
RUN case "${TARGETARCH}" in \
        amd64) arch=linux64 ;; \
        arm64) arch=linux-arm64 ;; \
    esac \
    && mkdir /opt/playwright && cd /opt/playwright \
    && npm_config_cache=/tmp/npm npm install --no-audit --no-fund --omit=dev "playwright@${PLAYWRIGHT_VERSION}" \
    && rm -rf /tmp/npm \
    && ln -s /opt/playwright/node_modules/.bin/playwright /usr/local/bin/playwright \
    && location="$(playwright install --dry-run --only-shell chromium | awk '/Install location:/{print $3; exit}')" \
    && mkdir -p "${location}" \
    && ln -s /opt/chrome-headless-shell "${location}/chrome-headless-shell-${arch}" \
    && touch "${location}/INSTALLATION_COMPLETE" \
    && HOME=/tmp node -e 'const { chromium } = require("playwright"); (async () => { const browser = await chromium.launch(); console.log("playwright launched", browser.version()); await browser.close(); })()'

COPY --chmod=0755 trust-egress-ca /usr/local/bin/trust-egress-ca
COPY check/ /opt/browser-check/

USER 65532:65532
