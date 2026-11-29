FROM ubuntu:26.10

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG NODE_VERSION=26.7.0
ARG NVM_VERSION=v0.40.7
ARG DOTNET_CHANNEL=11.0

ENV NVM_DIR=/home/agent/.nvm
ENV DOTNET_ROOT=/home/agent/.dotnet
ENV NPM_CONFIG_PREFIX=""
ENV PATH="${NVM_DIR}/versions/node/v${NODE_VERSION}/bin:${DOTNET_ROOT}:${PATH}"
ENV SHELL=/usr/bin/zsh

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        bash \
        ca-certificates \
        curl \
        git \
        passwd \
        tar \
        gzip \
        fd-find \
        jq \
        libatomic1 \
        ripgrep \
        vim \
        zsh \
        iputils-ping \
    && curl -sS https://starship.rs/install.sh | sh -s -- --yes \
    && curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --tarball \
    && rex version

RUN groupmod --new-name agent ubuntu \
    && usermod --login agent --home /home/agent --move-home --shell /usr/bin/zsh ubuntu \
    && mkdir -p /home/agent/workspace /home/agent/.local/bin \
        /home/agent/.local/share /home/agent/.local/state \
        /home/agent/.docker/sandbox/locks /home/agent/.pi/agent \
    && chown -hR agent:agent /home/agent

COPY --chown=agent:agent files/.aliases /home/agent/
COPY files/fonts/ /usr/local/share/

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

ENV HOME=/home/agent \
    PATH="/home/agent/.local/bin:${PATH}"

USER agent
ENV IS_SANDBOX=1
ARG PI_VERSION=1.7.0

RUN unset NPM_CONFIG_PREFIX npm_config_prefix \
    && mkdir -p "$NVM_DIR" \
    && curl -fsSL https://vite.plus | bash \
    && curl -fsSL \
        "https://raw.githubusercontent.com/nvm-sh/nvm/${NVM_VERSION}/install.sh" \
        | PROFILE=/dev/null NODE_VERSION= bash \
    && source "$NVM_DIR/nvm.sh" \
    && nvm install "$NODE_VERSION" \
    && nvm alias default "$NODE_VERSION" \
    && nvm cache clear \
    && npm install -g typescript "@earendil-works/pi-coding-agent@${PI_VERSION}" @angular/cli opensrc \
    && git config --global user.name "Londre Blocker" \
    && git config --global user.email "londre.blocker@gmail.com" \
    && git config --global core.editor "vim" \
    && curl -fsSL https://dot.net/v1/dotnet-install.sh \
        -o /tmp/dotnet-install.sh \
    && bash /tmp/dotnet-install.sh \
        --channel "$DOTNET_CHANNEL" \
        --install-dir "$DOTNET_ROOT" \
    && rm /tmp/dotnet-install.sh \
    && sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended \
    && printf '\n[ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"\n[ -f ~/.aliases ] && source ~/.aliases\n' >> ~/.zshrc \
    && printf '\neval "$(starship init zsh)"' >> ~/.zshrc

# Seed the profile before Pi adds the bundled packages to settings.json.
COPY --chown=agent:agent files/agent/ /home/agent/.pi/agent/

# Pi stores both the package list and npm modules under $HOME/.pi/agent.
# Do not mount a host directory over it when using the bundled packages.
RUN pi install npm:@dietrichgebert/ponytail --no-approve \
    && pi install npm:pi-subagents --no-approve \
    && pi install npm:pi-web-access --no-approve \
    && pi install npm:pi-intercom --no-approve \
    && wrong_owner=$(find /home/agent \( ! -user agent -o ! -group agent \) -print -quit) \
    && test -z "$wrong_owner"

WORKDIR /home/agent/workspace
ENTRYPOINT ["pi"]
CMD []
