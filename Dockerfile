# EduCAST: everything needed to plan, render, review and package lessons.
#
#   docker build -t educast .
#   docker run --rm -it --env-file .env -v "$PWD/runs:/app/runs" educast python -m educast --sample
#
# See DOCKER.md for the GUI, Studio and bundle player.

FROM node:20-bookworm-slim AS node

FROM python:3.10-slim-bookworm

ENV DEBIAN_FRONTEND=noninteractive \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_NO_CACHE_DIR=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    PLAYWRIGHT_BROWSERS_PATH=/ms-playwright \
    NPM_CONFIG_UPDATE_NOTIFIER=false

# System libraries: FFmpeg, Cairo/Pango for Manim, LaTeX + dvisvgm for MathTex,
# fonts, and a compiler for the few wheels that may build from source.
RUN apt-get update && apt-get install -y --no-install-recommends \
        build-essential pkg-config python3-dev \
        ffmpeg libcairo2-dev libpango1.0-dev \
        fontconfig fonts-liberation fonts-noto-cjk \
        texlive-latex-base texlive-latex-extra texlive-fonts-recommended \
        texlive-science cm-super dvisvgm \
        ca-certificates curl git tini \
    && rm -rf /var/lib/apt/lists/*

# Node.js 20 for the Remotion template (copied from the official image).
COPY --from=node /usr/local/bin/node /usr/local/bin/node
COPY --from=node /usr/local/lib/node_modules /usr/local/lib/node_modules
RUN ln -s /usr/local/lib/node_modules/npm/bin/npm-cli.js /usr/local/bin/npm \
    && ln -s /usr/local/lib/node_modules/npm/bin/npx-cli.js /usr/local/bin/npx \
    && node --version && npm --version

WORKDIR /app

# Python dependencies (pinned lock file), then Chromium + its system libraries.
# Remotion reuses this Chromium through PLAYWRIGHT_BROWSERS_PATH.
COPY requirements/ requirements/
RUN pip install -r requirements/lock.txt \
    && python -m playwright install --with-deps chromium \
    && rm -rf /var/lib/apt/lists/*

# Remotion template dependencies (pinned package-lock.json).
COPY educast/assets/remotion/package.json educast/assets/remotion/package-lock.json educast/assets/remotion/
RUN cd educast/assets/remotion && npm ci --no-fund --no-audit && npm cache clean --force

# Source last so code edits do not invalidate the layers above.
COPY . .

# Run as an unprivileged user. The pipeline writes into runs/ and into the
# Remotion template (scene props, output), so the app tree belongs to it.
ARG UID=1000
ARG GID=1000
RUN groupadd -g "${GID}" educast 2>/dev/null || true \
    && useradd -l -m -u "${UID}" -g "${GID}" -s /bin/bash educast \
    && mkdir -p /app/runs \
    && chown -R "${UID}:${GID}" /app /ms-playwright \
    && fc-cache -f >/dev/null

USER educast

# Quick self-check when the image builds: every renderer the pipeline probes.
RUN python - <<'EOF'
from educast.media import ffmpeg_available
from educast.agents.manim import manim_available
from educast.agents import remotion
import shutil
template = remotion.template_root()
checks = {
    "ffmpeg": ffmpeg_available(),
    "manim": manim_available(),
    "latex+dvisvgm": bool(shutil.which("latex") and shutil.which("dvisvgm")),
    "remotion (npx)": remotion.template_root().is_dir() and bool(shutil.which("npx")),
    "chromium": remotion.browser_executable(template) is not None,
}
for name, ok in checks.items():
    print(f"  {'ok ' if ok else 'MISSING'}  {name}")
assert all(checks.values()), checks
EOF

EXPOSE 8091 8080 8765

ENTRYPOINT ["/usr/bin/tini", "--"]
# Default: the public lesson composer. Visitors supply their own API key.
CMD ["python", "-m", "gui.public", "--host", "0.0.0.0", "--port", "8091"]
