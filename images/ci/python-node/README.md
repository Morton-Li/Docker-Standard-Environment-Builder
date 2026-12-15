# CI Python + Node.js

适合 Django、Flask、FastAPI 等项目在同一作业中测试 Python 后端并构建前端。[镜像配置](image.yaml)使用 Debian 13 Trixie、系统自带的 Python 3.13 和 Node.js 24。

## 使用

以下示例假设根目录包含 `pyproject.toml`、`uv.lock` 和 `package-lock.json`，项目已声明 pytest 和前端 `build` 脚本。组合标签在首次发布成功后可用。

```sh
docker run --rm -v "$PWD:/workspace" \
  mortonli/ci-python-node:python3.13-node24-trixie \
  bash -ec 'uv sync --locked && uv run --locked pytest && npm ci && npm run build'
```

使用 `requirements.txt` 的项目可以在容器中执行以下命令，依赖安装在项目虚拟环境中。

```sh
python -m venv .venv
.venv/bin/python -m pip install -r requirements.txt
.venv/bin/python -m pytest
```

## 语言工具与验证

`python` 和 `python3` 均指向 Python 3.13。镜像提供 pip、venv、uv、uvx、Python 开发头文件和 OpenSSL、libffi、PostgreSQL、MySQL、SQLite、JPEG、PNG、WebP、zlib 开发库。`UV_PYTHON_DOWNLOADS=0` 禁止 uv 自动下载其他解释器。Python 输出不缓冲，默认不写入字节码文件。

[Python 测试](test.sh)检查证书、压缩模块、SQLite 读写和开发库，编译包含 C 扩展的 wheel，再分别通过 pip 和 uv 安装到独立虚拟环境并验证导入。uv 测试同时验证锁文件同步。

[共用工具、本地构建与发布方式](../../../README.md)
