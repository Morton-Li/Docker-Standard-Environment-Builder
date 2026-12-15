ARG NODE_BASE_IMAGE=node:24-trixie
FROM ghcr.io/astral-sh/uv:0.13.15 AS uv
FROM ${NODE_BASE_IMAGE}

ARG PYTHON_VERSION=3.13
ENV CI=true \
    PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1 \
    PIP_DISABLE_PIP_VERSION_CHECK=1 \
    UV_PYTHON_DOWNLOADS=0

COPY --from=uv /uv /uvx /usr/local/bin/
RUN --mount=type=bind,source=common,target=/ci-common \
    set -eux; \
    bash /ci-common/install.sh \
        python3 python-is-python3 python3-dev python3-pip python3-venv python3-setuptools python3-wheel \
        libssl-dev libffi-dev libpq-dev default-libmysqlclient-dev libsqlite3-dev \
        libjpeg-dev zlib1g-dev libpng-dev libwebp-dev; \
    rm -rf /var/lib/apt/lists/*; \
    test "$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" = "$PYTHON_VERSION"; \
    python --version; \
    python -m pip --version; \
    uv --version

WORKDIR /workspace
CMD ["bash"]
