ARG NODE_BASE_IMAGE=node:24-bookworm
FROM ${NODE_BASE_IMAGE}

ARG PHP_VERSION=8.5

# Match the Debian and Sury mirrors used by the two Panel CI pipelines.
RUN set -eux; \
    cp /etc/apt/sources.list.d/debian.sources /tmp/debian.sources; \
    sed -i 's|http://deb.debian.org/debian-security|https://mirrors.aliyun.com/debian-security|g; s|http://deb.debian.org/debian|https://mirrors.aliyun.com/debian|g' /etc/apt/sources.list.d/debian.sources; \
    if ! apt-get update; then \
      cp /tmp/debian.sources /etc/apt/sources.list.d/debian.sources; \
      apt-get update; \
    fi; \
    apt-get install -y --no-install-recommends ca-certificates curl gettext-base git jq rsync unzip zip; \
    sury_mirror=https://mirrors.ustc.edu.cn/sury; \
    if ! curl --fail --silent --show-error --location --retry 3 --output /tmp/debsuryorg-archive-keyring.deb "$sury_mirror/debsuryorg-archive-keyring.deb"; then \
      sury_mirror=https://mirror.nju.edu.cn/sury; \
      curl --fail --silent --show-error --location --retry 3 --output /tmp/debsuryorg-archive-keyring.deb "$sury_mirror/debsuryorg-archive-keyring.deb"; \
    fi; \
    dpkg -i /tmp/debsuryorg-archive-keyring.deb; \
    printf 'deb [signed-by=/usr/share/keyrings/debsuryorg-archive-keyring.gpg] %s/php/ bookworm main\n' "$sury_mirror" > /etc/apt/sources.list.d/php.list; \
    if ! apt-get update; then \
      printf 'deb [signed-by=/usr/share/keyrings/debsuryorg-archive-keyring.gpg] https://mirror.nju.edu.cn/sury/php/ bookworm main\n' > /etc/apt/sources.list.d/php.list; \
      apt-get update; \
    fi; \
    apt-get install -y --no-install-recommends \
      "php${PHP_VERSION}-cli" \
      "php${PHP_VERSION}-bcmath" \
      "php${PHP_VERSION}-curl" \
      "php${PHP_VERSION}-gd" \
      "php${PHP_VERSION}-gmp" \
      "php${PHP_VERSION}-intl" \
      "php${PHP_VERSION}-mbstring" \
      "php${PHP_VERSION}-mysql" \
      "php${PHP_VERSION}-pgsql" \
      "php${PHP_VERSION}-redis" \
      "php${PHP_VERSION}-soap" \
      "php${PHP_VERSION}-sqlite3" \
      "php${PHP_VERSION}-xml" \
      "php${PHP_VERSION}-zip"; \
    curl --fail --silent --show-error --location --retry 3 https://getcomposer.org/installer --output /tmp/composer-setup.php; \
    curl --fail --silent --show-error --location --retry 3 https://composer.github.io/installer.sig --output /tmp/composer-setup.sig; \
    php -r 'if (hash_file("sha384", "/tmp/composer-setup.php") !== trim(file_get_contents("/tmp/composer-setup.sig"))) { exit(1); }'; \
    php /tmp/composer-setup.php --install-dir=/usr/local/bin --filename=composer; \
    rm -f /tmp/debian.sources /tmp/debsuryorg-archive-keyring.deb /tmp/composer-setup.php /tmp/composer-setup.sig; \
    rm -rf /var/lib/apt/lists/*; \
    node --version; \
    npm --version; \
    php --version; \
    composer --version

WORKDIR /workspace
CMD ["bash"]
