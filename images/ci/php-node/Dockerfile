ARG NODE_BASE_IMAGE=node:24-trixie
FROM ${NODE_BASE_IMAGE}

ARG PHP_VERSION=8.5
ENV CI=true

RUN --mount=type=bind,source=common,target=/ci-common \
    set -eux; \
    bash /ci-common/install.sh; \
    . /etc/os-release; \
    curl --fail --silent --show-error --location --retry 3 \
        https://packages.sury.org/debsuryorg-archive-keyring.deb \
        --output /tmp/debsuryorg-archive-keyring.deb; \
    dpkg -i /tmp/debsuryorg-archive-keyring.deb; \
    printf '%s\n' 'Types: deb' 'URIs: https://packages.sury.org/php/' \
        "Suites: ${VERSION_CODENAME:?}" 'Components: main' \
        'Signed-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg' \
        > /etc/apt/sources.list.d/php.sources; \
    apt-get -o APT::Update::Error-Mode=any update; \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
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
    rm -f /tmp/debsuryorg-archive-keyring.deb /tmp/composer-setup.php /tmp/composer-setup.sig; \
    rm -rf /var/lib/apt/lists/*; \
    php --version; \
    composer --version

WORKDIR /workspace
CMD ["bash"]
