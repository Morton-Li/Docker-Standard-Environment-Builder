#!/usr/bin/env bash
set -euo pipefail

test "$(python -c 'import sys; print("%d.%d" % sys.version_info[:2])')" = "$EXPECTED_RUNTIME_VERSION"
test "$(python -V)" = "$(python3 -V)"
test "$UV_PYTHON_DOWNLOADS" = 0
python -m pip --version
uv --version
uvx --version
pkg-config --exists libpq mysqlclient sqlite3 libpng libjpeg libwebp openssl libffi

python - <<'PY'
import bz2, gzip, lzma, sqlite3, ssl

assert ssl.create_default_context().get_ca_certs()
for codec in (gzip, bz2, lzma):
    assert codec.decompress(codec.compress(b"smoke")) == b"smoke"
with sqlite3.connect(":memory:") as db:
    db.execute("CREATE TABLE smoke (value TEXT)")
    db.execute("INSERT INTO smoke VALUES ('ok')")
    assert db.execute("SELECT value FROM smoke").fetchone() == ("ok",)
PY

# Build one native wheel locally and install it in two isolated environments.
cd "$(mktemp -d)"
cat > smoke.c <<'C'
#include <Python.h>
static struct PyModuleDef module = {PyModuleDef_HEAD_INIT, "ci_smoke", NULL, -1, NULL};
PyMODINIT_FUNC PyInit_ci_smoke(void) {
    PyObject *m = PyModule_Create(&module);
    if (m) PyModule_AddIntConstant(m, "answer", 42);
    return m;
}
C
cat > setup.py <<'PY'
from setuptools import Extension, setup
setup(name="ci-smoke", version="1.0", ext_modules=[Extension("ci_smoke", ["smoke.c"])])
PY
python -m pip wheel --use-pep517 --no-index --no-build-isolation --no-deps -w dist .
python -m venv pip-env
pip-env/bin/python -m pip install --no-index dist/*.whl
check='import ci_smoke; assert ci_smoke.answer == 42'
pip-env/bin/python -c "$check"

wheel=(dist/*.whl)
cat > pyproject.toml <<TOML
[project]
name = "smoke"
version = "1.0"
requires-python = "==$EXPECTED_RUNTIME_VERSION.*"
dependencies = ["ci-smoke==1.0"]
[tool.uv.sources]
ci-smoke = { path = "${wheel[0]}" }
TOML
uv lock --offline
uv sync --offline --locked
uv run --offline --locked python -c "$check"
printf 'Smoke test passed for %s on %s\n' "$(python --version)" "$(uname -m)"
