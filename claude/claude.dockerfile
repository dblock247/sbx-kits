ARG NODE_VERSION=26.7.0
ARG CLAUDE_VERSION=2.1.332

# Run the plugin installer on the builder's architecture, not under QEMU.
FROM --platform=$BUILDPLATFORM node:${NODE_VERSION}-bookworm-slim AS claude-plugins
ARG CLAUDE_VERSION
RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates git \
    && rm -rf /var/lib/apt/lists/* \
    && npm install -g --allow-scripts=@anthropic-ai/claude-code \
        "@anthropic-ai/claude-code@${CLAUDE_VERSION}" \
    && install -d -o node -g node /home/agent /home/agent/.claude

ENV HOME=/home/agent DISABLE_TELEMETRY=1
USER node
WORKDIR /home/agent
COPY --chown=node:node files/agent/settings.json /home/agent/.claude/settings.json
RUN claude plugin marketplace add DietrichGebert/ponytail \
    && claude plugin install ponytail@ponytail --scope user

FROM docker/sandbox-templates:shell-docker

SHELL ["/bin/bash", "-o", "pipefail", "-c"]

ARG NODE_VERSION
ARG NVM_VERSION=v0.40.7
ARG DOTNET_CHANNEL=11.0

ENV NVM_DIR=/home/agent/.nvm
ENV DOTNET_ROOT=/home/agent/.dotnet
ENV NPM_CONFIG_PREFIX=""
ENV HOME=/home/agent
ENV PATH="${HOME}/.local/bin:${NVM_DIR}/versions/node/v${NODE_VERSION}/bin:${DOTNET_ROOT}:${PATH}"
ENV SHELL=/usr/bin/zsh

USER root

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        git \
        fd-find \
        jq \
        libatomic1 \
        ripgrep \
        vim \
        zsh \
        iputils-ping \
    && curl -sS https://starship.rs/install.sh | sh -s -- --yes \
    && curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --tarball \
    && rex version \
    && usermod --shell /usr/bin/zsh agent \
    && install -d -o agent -g agent /home/agent/workspace /home/agent/.claude \
        /home/agent/.local /home/agent/.local/bin /home/agent/.local/share \
        /home/agent/.local/state /home/agent/.docker /home/agent/.docker/sandbox \
        /home/agent/.docker/sandbox/locks

ENV SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt \
    CURL_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    REQUESTS_CA_BUNDLE=/etc/ssl/certs/ca-certificates.crt \
    NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

USER agent
ENV IS_SANDBOX=1 \
    OPENSRC_HOME=/home/agent/.opensrc \
    DOTNET_ENVIRONMENT=Development \
    ASPNETCORE_ENVIRONMENT=Development
ARG CLAUDE_VERSION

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
    && npm install -g --allow-scripts=@anthropic-ai/claude-code,esbuild,opensrc \
        typescript "@anthropic-ai/claude-code@${CLAUDE_VERSION}" opensrc \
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
    && printf '\n[ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"\n' >> ~/.zshrc \
    && printf '\neval "$(starship init zsh)"\n' >> ~/.zshrc

COPY --chown=agent:agent files/agent/ /home/agent/.claude/
# The plugin registry records absolute paths; keep the same home in both stages.
# Copy only the shared settings and plugin data, not the native Claude binary.
COPY --from=claude-plugins --chown=agent:agent /home/agent/.claude/settings.json /home/agent/.claude/settings.json
COPY --from=claude-plugins --chown=agent:agent /home/agent/.claude/plugins/ /home/agent/.claude/plugins/

WORKDIR /home/agent/workspace
ENTRYPOINT ["claude"]
CMD []
