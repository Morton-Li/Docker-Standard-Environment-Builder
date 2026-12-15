# Docker Standard Environment Builder

为前后端项目提供可直接用于构建、打包和测试的 CI 镜像。后端语言不同的项目可以共用 Node.js 工具、工作目录和 CI 脚本。两张镜像均面向 `linux/amd64` 和 `linux/arm64`。

| 镜像与用法 | 系统 | Docker Hub 组合标签 |
| --- | --- | --- |
| [PHP 8.5 + Node.js 24](images/ci/php-node/README.md) | Debian 13 | `mortonli/ci-php-node:php8.5-node24-trixie` |
| [Python 3.13 + Node.js 24](images/ci/python-node/README.md) | Debian 13 | `mortonli/ci-python-node:python3.13-node24-trixie` |

组合标签在首次发布成功后可用。选定镜像后，将项目目录挂载到 `/workspace` 即可运行构建命令。

## 共用环境

- 默认工作目录为 `/workspace`，默认命令为 `bash`，环境变量 `CI=true`。
- 两张镜像统一使用 Debian 13 Trixie 和官方基础镜像 `node:24-trixie`，提供 npm、npx 和[固定版本的 pnpm](images/ci/common/pnpm-version)。有 `package-lock.json` 时使用 `npm ci`，有 `pnpm-lock.yaml` 时使用 `pnpm install --frozen-lockfile`。
- [公共安装脚本](images/ci/common/install.sh)提供编译工具、`pkg-config`、Git、SSH 客户端、CA 证书、`curl`、`wget`、`jq`、`envsubst`、`rsync`、`zip`、`unzip` 和 `xz`。测试与发布均使用基础镜像自带的 Debian 官方源和 npm 官方注册表，直接从各工具的上游获取依赖。
- 项目自行按锁文件安装依赖。数据库和 Redis 等服务由 CI 作业的服务容器提供。

## 本地构建与验证

在仓库根目录使用 Python 3 和 Docker Buildx 运行以下命令。按需选择镜像，把平台改为 `linux/amd64` 即可验证另一架构。跨架构运行需要 Docker 已支持目标平台。

```sh
python3 -B scripts/check_image.py php-node linux/arm64
python3 -B scripts/check_image.py python-node linux/arm64
```

脚本从各自的 `image.yaml` 读取构建参数，以 `images/ci` 为构建上下文。生成的本地标签为 `ci-php-node:check-arm64` 和 `ci-python-node:check-arm64`。可加 `--skip-build` 测试已有的本地镜像。

脚本校验架构、工作目录和默认命令，随后在断网容器中运行[公共测试](images/ci/test.sh)和各镜像的语言测试。公共测试会检查 Trixie、Debian 软件源和 npm 注册表配置，并用 npm 和 pnpm 分别从锁文件安装本地依赖并执行构建。

## 配置与发布

每张镜像的 `image.yaml` 使用相同的扁平字段，声明 Docker Hub 仓库、基础镜像、Debian 版本、Node.js 主版本、语言版本和 `stable_default`。语言字段使用 `php` 或 `python`。可独立查看标签或检查发布规则。

```sh
python3 -B scripts/image_metadata.py images/ci/python-node/image.yaml
python3 -B -m unittest discover -s scripts
```

两个镜像的 GitHub Actions 入口共用[构建与发布工作流](.github/workflows/ci-image.yml)。

- 面向 `develop` 或 `main` 的 PR，以及向这两个分支推送的提交，均执行双架构测试。
- 只有 `main` 可以发布。修改单个镜像的 Dockerfile 或 `image.yaml` 时，仅发布该镜像。修改 `images/ci/common/` 下的共用构建文件时，两张镜像分别通过测试后各自发布。只改文档、测试或工作流不会自动发布。
- 可在 `main` 手动运行某个镜像的工作流，获取上游补丁。发布前需准备对应的 Docker Hub 仓库，并在 GitHub Actions 中配置 `DOCKER_USERNAME` 和 `DOCKER_ACCESS_TOKEN`。建议为 `main` 启用分支保护，要求双架构测试通过。
- 组合标签随补丁更新。`stable_default: true` 时还会更新该镜像的 `latest`。需要精确复现时，使用发布摘要中的多平台 `仓库名@sha256:…` 引用。
