# CI PHP + Node.js

供 PHP/Node.js 项目构建、打包、静态检查和测试使用的通用 Debian 镜像，适用于 Laravel/Vite 等项目。配置见 [`image.yaml`](image.yaml)：Debian 12 Bookworm、PHP 8.5 CLI、Node.js 24。

镜像预装 npm、Composer、`git`、`unzip`、`zip`、`curl`、`jq`、`envsubst`（由 `gettext-base` 提供）、`rsync` 和 CA 证书。

PHP 扩展包括 `bcmath`、`curl`、`gd`（PNG/JPEG/WebP/FreeType）、`gmp`、`intl`、`mbstring`、MySQL/PDO MySQL、PostgreSQL/PDO PostgreSQL、SQLite/PDO SQLite、`redis`、`soap`、XML/DOM/XMLWriter 和 `zip`。基本测试同时确认 `pcntl`、`posix`、`sockets`、`exif`、`sodium` 及邮箱所需的原生扩展可用。

镜像不包含项目自己的 Composer/npm 依赖。MySQL、PostgreSQL 和 Redis 等服务由具体 CI 作业的 service 容器提供。

## 使用

Docker Hub 仓库：`mortonli/ci-php-node`。组合标签 `php8.5-node24-bookworm` 会随该组合的补丁更新而移动。`latest` 指向 `image.yaml` 中 `stable_default: true` 的稳定默认组合。

```sh
docker run --rm -v "$PWD:/workspace" -w /workspace \
  mortonli/ci-php-node:php8.5-node24-bookworm \
  bash -lc 'composer install --no-interaction && npm ci && npm run build'
```

该组合标签在首次发布成功前不可拉取。镜像工作目录为 `/workspace`，默认命令为 `bash`。

## 本地构建与基本测试

```sh
docker buildx build --platform linux/arm64 --load \
  -t ci-php-node:local images/ci/php-node

docker run --rm --platform linux/arm64 \
  -e EXPECTED_PHP_VERSION=8.5 \
  -e EXPECTED_NODE_MAJOR=24 \
  -e EXPECTED_DEBIAN_MAJOR=12 \
  -v "$PWD/images/ci/php-node/test.sh:/test.sh:ro" \
  ci-php-node:local bash /test.sh
```

在 x86 主机上可以把两处 `linux/arm64` 改为 `linux/amd64`。GitHub Actions 会分别构建并测试两种平台。测试涵盖扩展与工具可用性、GD 三种图片格式的实际编解码、FreeType 支持、PDO 驱动、SQLite 读写、GMP 大整数运算和 Sodium Ed25519 签名验证。

项目可以在该镜像内运行 `composer check-platform-reqs --lock`，按自己的锁文件检查生产及开发依赖的平台要求。

## 标签与精确版本

组合标签和 `latest` 都是可移动的：镜像构建内容改变，或手动重建以获取新的补丁时，它们会指向新的镜像。需要完全固定构建结果时，使用发布作业摘要中的多平台 `mortonli/ci-php-node@sha256:...` 引用。旧的 `php8.5-node24-debian12-r1` 标签保持可用，供已引用它的用户继续使用。

上游 PHP 包在不同架构上的补丁发布可能不同步；测试验证所声明的 PHP 8.5 和 Node.js 24 版本线，精确内容由各次发布的 digest 确定。
