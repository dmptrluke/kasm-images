ARG BASE_IMAGE=core-ubuntu-noble
ARG BASE_TAG=1.19.0-rolling-weekly
FROM docker.io/kasmweb/${BASE_IMAGE}:${BASE_TAG}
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
    zoxide fzf bat python3-pip python3-venv \
    thunar-archive-plugin jq gnupg2 xfce4-taskmanager \
    unzip zip nano xdotool xarchiver ca-certificates build-essential python3-setuptools python3-virtualenv \
    tmux btop rsync mtr-tiny fonts-inter fonts-noto-core fonts-noto-mono \
    fonts-noto-color-emoji fonts-jetbrains-mono papirus-icon-theme \
    breeze-cursor-theme gtk2-engines-murrine sassc xfce4-whiskermenu-plugin && \
    apt-get clean && rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*

COPY src/install_fonts.sh src/install_desktop.sh src/install_cli.sh src/install_selected_apps.sh /tmp/kasm-custom/
RUN bash /tmp/kasm-custom/install_fonts.sh && \
    bash /tmp/kasm-custom/install_desktop.sh && \
    bash /tmp/kasm-custom/install_cli.sh "$TARGETARCH" && \
    bash /tmp/kasm-custom/install_selected_apps.sh "$TARGETARCH" && \
    rm -rf /tmp/kasm-custom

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

# Desktop integration adapted from Kasm workspaces-images release/1.19.0
# (a56260d1a83afa3cda88a85df17057d8d585739e), VS Code installer and desktop finalization.
RUN mkdir -p "$HOME/Desktop" && \
    for entry in /usr/share/applications/code.desktop /usr/share/applications/com.microsoft.VSCode.desktop; do \
        if [ -f "$entry" ]; then install -m 0755 "$entry" "$HOME/Desktop/code.desktop"; break; fi; \
    done && \
    test -s "$HOME/Desktop/code.desktop" && \
    install -m 0755 /usr/share/applications/vivaldi-stable.desktop "$HOME/Desktop/vivaldi-stable.desktop" && \
    rm -f /etc/X11/xinit/Xclients

COPY src/configure_profile.py /usr/local/lib/kasm-custom/configure_profile.py
RUN chsh -s /bin/zsh kasm-user && \
    python3 /usr/local/lib/kasm-custom/configure_profile.py "$HOME" && \
    python3 /usr/local/lib/kasm-custom/configure_profile.py --install-hook
COPY ./src/.zshrc $HOME/
RUN chown 1000:0 $HOME && $STARTUPDIR/set_user_permission.sh $HOME

ENV SHELL=/bin/zsh
ENV HOME=/home/kasm-user
WORKDIR $HOME
RUN mkdir -p $HOME && chown -R 1000:0 $HOME
USER 1000
CMD ["--tail-log"]
