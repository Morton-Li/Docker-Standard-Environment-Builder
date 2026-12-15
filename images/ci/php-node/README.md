# CI PHP + Node.js

适合 Laravel、Vite 等项目在同一作业中安装 PHP 依赖、测试和构建前端。[镜像配置](image.yaml)使用 Debian 13 Trixie、PHP 8.5 CLI 和 Node.js 24。PHP 及其扩展来自 Sury 上游仓库，构建时根据系统发行版代号选择软件包。

## 使用

以下示例假设项目根目录包含 `composer.lock`、`package-lock.json` 和前端 `build` 脚本。组合标签在首次发布成功后可用。

```sh
docker run --rm -v "$PWD:/workspace" \
  mortonli/ci-php-node:php8.5-node24-trixie \
  bash -ec 'composer install --no-interaction && npm ci && npm run build'
```

可运行 `composer check-platform-reqs --lock` 检查项目锁文件所需的 PHP 扩展和版本。不同架构的上游 PHP 补丁版本可能不同。

## 语言工具与验证

镜像提供 Composer，PHP 扩展包括 `bcmath`、`curl`、`gd`、`gmp`、`intl`、`mbstring`、MySQL、PostgreSQL、SQLite 及对应 PDO 驱动、`redis`、`soap`、XML/DOM/XMLWriter、`zip`、`pcntl`、`posix`、`sockets`、`exif` 和 `sodium`。

[PHP 测试](test.sh)检查扩展与驱动、GD 的 PNG/JPEG/WebP 编解码和 FreeType 支持、SQLite 读写、GMP 大整数运算与 Sodium Ed25519 签名验证。

[共用工具、本地构建与发布方式](../../../README.md)
