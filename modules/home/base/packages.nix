# 用户级基础软件集合：总是启用的日常工具和开发环境。
# 可选桌面软件、无官方开关的应用应放到 modules/home/apps/ 或 feature 模块。
{pkgs, ...}: {
  home.packages = with pkgs; [
    # 日常与文件管理
    fastfetch
    yazi
    zip
    xz
    unzip
    p7zip
    unrar
    ripgrep
    jq
    yq-go
    eza
    fzf

    # 网络诊断与传输
    mtr
    iperf3
    dnsutils
    ldns
    aria2
    socat
    nmap
    ipcalc

    # 开发工具（C/C++、嵌入式、Nix 格式化）
    vscode
    neovim
    direnv
    llvm
    clang-tools
    cmake
    ninja
    gnumake
    gcc-arm-embedded
    alejandra
    just
    python313
    nodejs

    # 办公/文档
    texstudio
    wpsoffice-cn
    libreoffice
    folio

    # AI 客户端（opencode / opencode-desktop 在 apps/opencode.nix）
    cherry-studio
    cc-switch
    codex
    claude-code
    claude-monitor
    repomix

    # 通用 CLI 工具
    cowsay
    file
    which
    tree
    gnused
    gnutar
    gawk
    zstd
    gnupg
    glow
    bat
    uv

    # 音乐/媒体/逻辑电路
    splayer-next
    go-musicfox
    netease-cloud-music-gtk
    waylyrics
    logisim-evolution
    piliplus

    # 浏览器/即时通讯
    brave
    telegram-desktop
    qq
    wechat

    # 系统监控/诊断
    btop
    iotop
    iftop
    netcat
    aircrack-ng
    wireshark
    termshark
    strace
    ltrace
    lsof
    sysstat
    lm_sensors
    ethtool
    pciutils
    usbutils
    ntfs3g
    polkit

    # Nix 相关工具（nom/nh/du/tree）
    nix-output-monitor
    nh
    nix-du
    nix-tree

    # 云盘
    baidupcs-go
  ];
}
