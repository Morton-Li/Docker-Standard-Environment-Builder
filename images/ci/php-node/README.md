# CI PHP + Node.js

供 Laravel/Vite 项目打包、静态检查和测试使用的 Debian 镜像。首版配置见 [`image.yaml`](image.yaml)：Debian 12 Bookworm、PHP 8.5 CLI、Node.js 24，以及镜像修订版本 1。

镜像预装 npm、Composer、`git`、`unzip`、`zip`、`curl` 和 CA 证书。PHP 扩展包括 `bcmath`、`curl`、`intl`、`mbstring`、MySQL/PDO MySQL、SQLite/PDO SQLite、XML/DOM/XMLWriter 和 `zip`；`pcntl` 等随 PHP CLI 包提供。镜像不包含项目自己的 Composer/npm 依赖，也不运行 MySQL 服务。

## 使用

Docker Hub 仓库：`mortonli/ci-php-node`。首版的版本标签为 `php8.5-node24-debian12-r1`。`latest` 指向 `image.yaml` 中 `stable_default: true` 的稳定默认组合。

```sh
docker run --rm -v "$PWD:/workspace" -w /workspace \
  mortonli/ci-php-node:php8.5-node24-debian12-r1 \
  bash -lc 'composer install --no-interaction && npm ci && npm run build'
```

该标签在首次发布成功前不可拉取。镜像工作目录为 `/workspace`，默认命令为 `bash`。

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

在 x86 主机上可以把两处 `linux/arm64` 改为 `linux/amd64`。GitHub Actions 会分别构建并测试两种平台。

## 版本约定

版本标签由 PHP、Node.js、Debian 的版本线及镜像修订号组成。更新 Dockerfile 或已有组合时，增加 `image.yaml` 的 `revision`；切换组件版本时填写新组合及其修订号。发布作业会拒绝覆盖 Docker Hub 上已有的版本标签。基础镜像与软件包可能更新补丁版本，且上游 PHP 包在不同架构上的补丁发布可能不同步；测试会验证所声明的 PHP 8.5 和 Node.js 24 版本线。发布后应保留对应版本标签，不用相同标签重新构建。
