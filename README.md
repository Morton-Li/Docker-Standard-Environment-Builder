# Docker Standard Environment Builder

构建、测试并发布按用途分类的标准环境镜像。当前首张镜像是 [`images/ci/php-node/`](images/ci/php-node/README.md)，用于 PHP + Node.js 项目的打包和测试。`images/production/` 将在有具体运行需求时再创建。

## 镜像目录

| 用途 | 镜像 | Docker Hub 仓库 |
| --- | --- | --- |
| CI 打包与测试 | PHP 8.5 + Node.js 24 + Debian 12 | `mortonli/ci-php-node` |

每张镜像的 `image.yaml` 集中记录目标仓库、组件版本、基础镜像、修订号和是否作为稳定默认组合。首张镜像的版本标签为 `php8.5-node24-debian12-r1`。

## 自动化流程

- 功能分支向 `develop` 或 `main` 提交 Pull Request，以及 `develop` 分支收到提交时，GitHub Actions 对 `linux/amd64` 与 `linux/arm64` 分别构建并运行基本测试，不推送镜像。
- `main` 收到提交时也先执行相同测试。只有镜像版本标签相对上次 `main` 提交发生变化、两个平台测试都通过、且 Docker Hub 上不存在该版本标签，才共同发布多平台镜像。
- `stable_default: true` 时同时更新 `latest`。修改镜像构建内容必须产生新的版本标签；当前组合通常增加 `revision`。单纯修改文档或工作流不会触发重复发布。

发布前，在 Docker Hub 创建公开仓库 `mortonli/ci-php-node`，并在 GitHub 仓库配置 Actions Secrets：`DOCKER_USERNAME` 和 `DOCKER_ACCESS_TOKEN`。发布权限仅由 `main` 分支的工作流使用；建议为 `main` 设置分支保护，要求双平台测试通过后才能合并。

本地可以运行以下只读元数据检查：

```sh
python3 scripts/image_metadata.py images/ci/php-node/image.yaml
```

镜像的构建和烟雾测试命令见[镜像说明](images/ci/php-node/README.md)。
