# Docker Standard Environment Builder

构建、测试并发布按用途分类的标准环境镜像。当前首张镜像是 [`images/ci/php-node/`](images/ci/php-node/README.md)，用于 PHP + Node.js 项目的打包和测试。`images/production/` 将在有具体运行需求时再创建。

## 镜像目录

| 用途 | 镜像 | Docker Hub 仓库 |
| --- | --- | --- |
| CI 打包与测试 | PHP 8.5 + Node.js 24 + Debian 12 | `mortonli/ci-php-node` |

每张镜像的 `image.yaml` 集中记录目标仓库、组件版本、基础镜像和是否作为稳定默认组合。首张镜像使用随构建更新的组合标签 `php8.5-node24-bookworm`；需要固定确切内容时，使用发布作业记录的多平台 digest。

## 自动化流程

- 功能分支向 `develop` 或 `main` 提交 Pull Request，以及 `develop` 分支收到提交时，GitHub Actions 对 `linux/amd64` 与 `linux/arm64` 分别构建并运行基本测试，不推送镜像。
- `main` 收到镜像配置或 Dockerfile 变更时也先执行相同测试；两个平台通过后，共同发布多平台镜像并更新组合标签。
- 可在 `main` 上手动运行工作流，以相同配置获取新的基础镜像或软件包补丁。手动重建同样先经过双平台测试。
- `stable_default: true` 时同时更新 `latest`。组合标签和 `latest` 是可移动的使用入口；发布作业在运行摘要中记录不可变的多平台 digest，供需要精确固定镜像的用户使用。单纯修改文档或工作流不会在 `main` 自动重复发布。

Docker Hub 仓库 `mortonli/ci-php-node` 的发布凭证通过 GitHub Actions Secrets `DOCKER_USERNAME` 和 `DOCKER_ACCESS_TOKEN` 提供。发布权限仅由 `main` 分支的工作流使用；建议为 `main` 设置分支保护，要求双平台测试通过后才能合并。旧的 `php8.5-node24-debian12-r1` 标签保持可用，新的标签方案不会删除它。

本地可以运行以下只读元数据检查：

```sh
python3 scripts/image_metadata.py images/ci/php-node/image.yaml
```

镜像的构建和烟雾测试命令见[镜像说明](images/ci/php-node/README.md)。
