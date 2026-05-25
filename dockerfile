FROM ubuntu:26.04

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=America/Sao_Paulo

ARG USER_UID=1000
ARG USER_GID=1000

RUN apt-get update && apt-get install -y \
    tzdata \
    tmux \
    zsh \
    git \
    curl \
    wget \
    bc \
    ca-certificates \
    unzip \
    fontconfig \
    locales \
    lua5.1 \
    luajit \
    luarocks \
    neovim \
    build-essential \
    make \
    cmake \
    python3 \
    python3-pip \
    python3-venv \
    nodejs \
    npm \
    golang \
    ripgrep \
    fd-find \
    xclip \
    wl-clipboard \
    sqlite3 \
    libsqlite3-dev \
    jq \
    openjdk-17-jre-headless \
    && ln -fs /usr/share/zoneinfo/$TZ /etc/localtime \
    && dpkg-reconfigure -f noninteractive tzdata \
    && rm -rf /var/lib/apt/lists/*

# -----------------------------------------------------------------------------
# Install uv
# -----------------------------------------------------------------------------
# Copies the optimized standalone binaries directly into the global execution path
COPY --from=ghcr.io/astral-sh/uv:latest /uv /uvx /bin/

# -----------------------------------------------------------------------------
# Install Lazygit
# -----------------------------------------------------------------------------
RUN LAZYGIT_VERSION=$(curl -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": "v\K[^"]*') && \
    curl -Lo lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/latest/download/lazygit_${LAZYGIT_VERSION}_Linux_x86_64.tar.gz" && \
    tar xf lazygit.tar.gz lazygit && \
    install lazygit /usr/local/bin && \
    rm -f lazygit lazygit.tar.gz

# -----------------------------------------------------------------------------
# Set up UTF-8 Locale
# -----------------------------------------------------------------------------
RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8

# Create user
RUN \
    if getent passwd ${USER_UID} > /dev/null; then \
        userdel -f $(getent passwd ${USER_UID} | cut -d: -f1); \
    fi && \
    if ! getent group ${USER_GID} > /dev/null; then \
        groupadd -g ${USER_GID} mtfrsantos; \
    fi && \
    useradd -m -u ${USER_UID} -g ${USER_GID} -s /bin/zsh mtfrsantos

USER mtfrsantos
WORKDIR /home/mtfrsantos

# -----------------------------------------------------------------------------
# Add local bin & Rust Cargo to PATH
# -----------------------------------------------------------------------------
ENV PATH="/home/mtfrsantos/.local/bin:/home/mtfrsantos/.cargo/bin:${PATH}"

# Create symlink for fd-find so Neovim plugins (like Telescope) can find it
RUN mkdir -p ~/.local/bin && \
    ln -s /usr/bin/fdfind ~/.local/bin/fd

# -----------------------------------------------------------------------------
# Install Rust Toolchain
# -----------------------------------------------------------------------------
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

# -----------------------------------------------------------------------------
# Install FiraCode Nerd Font
# -----------------------------------------------------------------------------
RUN mkdir -p ~/.local/share/fonts && \
    curl -fLo /tmp/FiraCode.zip https://github.com/ryanoasis/nerd-fonts/releases/latest/download/FiraCode.zip && \
    unzip -q /tmp/FiraCode.zip -d ~/.local/share/fonts && \
    fc-cache -fv && \
    rm /tmp/FiraCode.zip

# -----------------------------------------------------------------------------
# Install Oh My Zsh, Custom Theme & Enable Vi-Mode
# -----------------------------------------------------------------------------
RUN sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended

RUN git clone https://github.com/mtfrsantos/my-bira /tmp/my-bira && \
    THEME_FILE=$(find /tmp/my-bira -name "*.zsh-theme" | head -n 1) && \
    cp "$THEME_FILE" ~/.oh-my-zsh/custom/themes/my-bira.zsh-theme && \
    sed -i 's/ZSH_THEME="robbyrussell"/ZSH_THEME="my-bira"/g' ~/.zshrc && \
    # Enable vi-mode plugin in zsh
    sed -i 's/plugins=(git)/plugins=(git vi-mode)/g' ~/.zshrc && \
    rm -rf /tmp/my-bira

# -----------------------------------------------------------------------------
# Setup Neovim
# -----------------------------------------------------------------------------
RUN git clone https://github.com/mtfrsantos/clean-nvim ~/.config/nvim
RUN nvim --headless "+Lazy! restore" +qa
RUN nvim --headless "+MasonToolsInstallSync" +qa

# -----------------------------------------------------------------------------
# Install TPM & Configure Tmux
# -----------------------------------------------------------------------------
RUN git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm

# Copy your local "tmux.conf" and assign it properly
COPY --chown=mtfrsantos:mtfrsantos tmux.conf /home/mtfrsantos/.tmux.conf

# Install TPM plugins headlessly during image build
RUN tmux start-server && \
    tmux new-session -d && \
    ~/.tmux/plugins/tpm/scripts/install_plugins.sh && \
    tmux kill-server

# Default command starts tmux
CMD ["tmux"]
