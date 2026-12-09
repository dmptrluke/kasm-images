ARG KASM_VERSION=1.19.0
FROM docker.io/kasmweb/ubuntu-noble-desktop:${KASM_VERSION}-rolling-weekly
ARG TARGETARCH
USER root
SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ENV HOME=/home/kasm-default-profile
ENV STARTUPDIR=/dockerstartup
ENV INST_SCRIPTS=$STARTUPDIR/install
WORKDIR $HOME

# Install software from the signed Ubuntu repositories.
RUN apt-get update && \
    DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    dbus dbus-broker dnsutils iputils-ping wget zsh git curl \
    zoxide fzf bat python3-pip python3-bs4 python3-venv \
    thunar-archive-plugin jq gnupg2 xfce4-taskmanager \
    unzip inkscape xarchiver ca-certificates rustup build-essential && \
    apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

COPY ./src/install_fonts.sh $INST_SCRIPTS/fonts/
RUN bash $INST_SCRIPTS/fonts/install_fonts.sh && rm -rf $INST_SCRIPTS/fonts/

# Install current stable Rust centrally, without granting users write access
# to the shared toolchain. Cargo uses each user's own home for its cache.
RUN export RUSTUP_HOME=/opt/rustup CARGO_HOME=/tmp/rust-cargo; \
    rustup default stable && \
    ln -s "$(dirname "$(rustup which rustc)")" /opt/rust-toolchain-bin && \
    chmod -R a-w /opt/rustup && \
    /opt/rust-toolchain-bin/rustc --version && \
    rm -rf "$CARGO_HOME"
ENV PATH=/opt/rust-toolchain-bin:$PATH

# 1Password's signed APT repository (desktop package is AMD64 only here).
RUN if [ "$TARGETARCH" = amd64 ]; then \
        set -e; \
        curl --fail --silent --show-error --location \
            https://downloads.1password.com/linux/keys/1password.asc \
            -o /tmp/1password.asc; \
        fingerprint="$(gpg --batch --show-keys --with-colons /tmp/1password.asc | awk -F: '$1 == "fpr" {print $10; exit}')"; \
        test "$fingerprint" = 3FEF9748469ADBE15DA7CA80AC2D62742012EA22; \
        gpg --batch --dearmor --output /usr/share/keyrings/1password-archive-keyring.gpg /tmp/1password.asc; \
        chmod 0644 /usr/share/keyrings/1password-archive-keyring.gpg; \
        echo 'deb [arch=amd64 signed-by=/usr/share/keyrings/1password-archive-keyring.gpg] https://downloads.1password.com/linux/debian/amd64 stable main' > /etc/apt/sources.list.d/1password.list; \
        apt-get update; \
        DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends 1password; \
        apt-get clean; \
        rm -rf /var/lib/apt/lists/* /tmp/1password.asc; \
    fi

RUN chsh -s /bin/zsh kasm-user
COPY ./src/.zshrc $HOME/
RUN chown 1000:0 $HOME && $STARTUPDIR/set_user_permission.sh $HOME

ENV HOME=/home/kasm-user
WORKDIR $HOME
RUN mkdir -p $HOME && chown -R 1000:0 $HOME
USER 1000
