# 配置架构

> 本文档面向人类和 AI agent。修改配置前先读本文件、根目录 `AGENTS.md` 和
> `doc/UPGRADE.md`。当前状态与模块边界以本文件为准；后续计划见 `doc/BACKLOG.md`。

## 1. 设计目标

- 单机可读、可理解、可回滚；
- 系统级与用户级分离，主机硬件与共享功能分离；
- 可选软件、桌面和功能使用 `enable` 开关，基础设施保持 always-on；
- 尽量使用 NixOS / Home Manager 官方 options，避免重复包装和自定义框架；
- 显式 imports，路径和 option 名称一一对应，便于人类和 agent 定位；
- 通过 eval tests、Nix 配置校验和静态检查在 CI 中尽早发现问题。

## 2. 目录结构

```text
.
├── flake.nix                     # inputs、mkHost、homeConfigurations、checks、devShell、nixConfig
├── flake.lock                    # 由 nix flake update 生成，不手动编辑
├── AGENTS.md                     # agent 操作指引
├── Justfile                      # 常用命令入口
├── statix.toml                   # statix 规则配置
├── hosts/
│   └── e490/
│       ├── default.nix           # 主机硬件 imports + 系统功能开关 + 用户挂载
│       ├── hardware-configuration.nix
│       ├── variables.nix         # hostName
│       ├── graphics.nix          # E490 Intel/AMD GPU、32-bit 图形、switcheroo
│       └── printing.nix          # Brother DCP-7057、CUPS/ipp-usb/sane
├── modules/
│   ├── nixos/                    # 系统级模块，modules/nixos/default.nix 显式 imports
│   │   ├── base/                 # always-on：core/network/audio/fonts/packages/systemd
│   │   ├── desktop/              # niri/dms-greeter/gnome/kde/hyprland/libinput
│   │   ├── gaming.nix            # Steam + GameMode + MangoHud + gamescope 组合
│   │   ├── network/              # proxy（多后端）、localsend
│   │   ├── input/fcitx5.nix      # fcitx5 + Rime
│   │   └── system/               # bluetooth/performance/flatpak/appimage
│   └── home/                     # 用户级模块，modules/home/default.nix 显式 imports
│       ├── base/                 # appearance/git/shell/packages（always-on）
│       ├── agents/               # codex/claude-code/opencode（官方 programs.* 配置）
│       ├── apps/                 # clash-verge/ghostty/obsidian
│       ├── desktop/              # niri/hyprland/gnome
│       ├── input/rime.nix        # Rime 用户配置
│       └── system/flatpak.nix    # Flatpak 用户级镜像/应用初始化
├── users/
│   └── drinkto/
│       └── default.nix           # 用户身份、stateVersion、用户层开关、git 身份
├── settings/
│   ├── default.nix               # substituters、permittedInsecurePackages
│   └── theme.nix                 # 颜色/字体/光标纯数据
├── doc/
│   ├── desktops/                 # Niri/GNOME/KDE/Hyprland/Steam 文档
│   ├── ARCHITECTURE.md
│   ├── DECISIONS.md              # 架构决策记录
│   ├── PROXY.md                  # 代理后端配置与切换
│   ├── UPGRADE.md                # 升级流程
│   ├── WORKAROUNDS.md            # 临时方案与移除条件
│   └── MAINTENANCE.md
└── wallpapers/
```

## 3. 分层职责

定位一次改动时，从开关入口开始：系统功能看 `hosts/e490/default.nix`，
用户功能看 `users/drinkto/default.nix`；再沿对应的 `modules/*/default.nix`
显式 import 找到实现。`flake.nix` 负责组合和检查，不在这里写具体服务配置。

| 层 | 位置 | 放什么 | 不放什么 |
| :--- | :--- | :--- | :--- |
| 入口 | `flake.nix` | inputs、`mkHost`/`mkHome`、checks、devShell、formatter | 具体 `services.*` 或大量包列表 |
| 主机 | `hosts/e490/` | 硬件、GPU、打印机、主机功能开关、用户挂载 | 通用桌面/软件配置 |
| 系统基础 | `modules/nixos/base/` | 永远需要的 Nix/boot/locale/网络/音频/字体/基础包 | 可选软件开关 |
| 系统功能 | `modules/nixos/{desktop,gaming,network,input,system}/` | 可开关的系统功能，组合官方配置 | 个人身份、个人 dotfiles |
| 用户基础 | `modules/home/base/` | 通用外观、git、shell、基础 CLI 工具 | 可选桌面、个人软件开关 |
| 用户软件 | `modules/home/apps/`、`modules/home/agents/` | 单软件配置/无官方模块的包装/编码 agent 配置 | 系统级服务 |
| 用户入口 | `users/drinkto/default.nix` | 用户身份、stateVersion、用户层开关 | 大量软件配置 |
| 数据 | `settings/` | 镜像源、insecure 包、theme 纯数据 | 模块逻辑 |
| 文档 | `doc/`、`AGENTS.md` | 架构、升级、workaround、桌面/代理说明 | 与实际路径矛盾的旧说明 |

主机名、GPU、打印、电源等 E490 专属配置在 `hosts/e490/`；`modules/` 只放共享逻辑。
`system.stateVersion` 在 host，`home.stateVersion` 在 user，不放进全局 `settings`。

## 4. enable 开关规则

### 4.1 官方 options 优先

简单软件直接用 NixOS/Home Manager 官方开关：

```nix
programs.kitty.enable = true;
programs.ghostty.enable = true;
programs.zsh.enable = true;
services.openssh.enable = true;
hardware.bluetooth.enable = true;
```

不要为仅有单个官方开关的软件再造 `modules.apps.foo.enable` 包装。

### 4.2 组合功能使用 `modules.*.enable`

只有涉及多个官方配置、依赖或互斥关系的功能，才在模块中用 `lib.mkEnableOption` 定义自定义开关：

```nix
# modules/nixos/desktop/niri.nix
options.modules.desktop.niri.enable = lib.mkEnableOption "Niri desktop";
config = lib.mkIf cfg.enable {
  programs.niri.enable = true;
  programs.niri.useNautilus = false;
  environment.systemPackages = [ pkgs.xwayland-satellite ];
  services.displayManager.defaultSession = lib.mkDefault "niri";
};
```

当前主要开关：

```nix
# hosts/e490/default.nix
modules = {
  desktop = {
    dms-greeter.enable = true;
    niri.enable = true;
    libinput.enable = true;
  };
  gaming.steam.enable = true;
  network = {
    proxy.enable = true;
    proxy.backend = "clash-verge";
    localsend.enable = true;
  };
  input.fcitx5.enable = true;
  system = {
    bluetooth.enable = true;
    performance.enable = true;
    flatpak.enable = true;
    appimage.enable = true;
  };
};
```

用户层开关在 `users/drinkto/default.nix`：

```nix
modules.home = {
  desktop.niri.enable = true;
  apps = {
    clash-verge.enable = true;
    obsidian.enable = true;
  };
  input.rime.enable = true;
  system.flatpak.enable = true;
};
programs.kitty.enable = true;
programs.ghostty.enable = true;
programs.claude-code.enable = true;
programs.codex.enable = true;
programs.opencode.enable = true;
```

编码 agent（Codex / Claude Code / OpenCode）的模块在 `modules/home/agents/`：
它们不定义自定义 `enable` 开关，而是直接跟随官方 `programs.*.enable`：
- `codex.nix`：启用时合并最小安全设置到 `~/.codex/config.toml`；
- `claude-code.nix`：启用时合并非敏感设置并安装 `claude-monitor`；
- `opencode.nix`：启用 `programs.opencode` 时同时安装 `opencode-desktop`。
登录态/API key/MCP 等运行时配置留在用户目录，不写进 Nix store 或 git。

### 4.3 禁止事项

- 禁止为官方已有 `programs.*.enable`/`services.*.enable` 的单一软件再套同义开关；
- 禁止自定义自动发现/switchboard 取代标准 imports（当前规模不需要）；
- 禁止用注释掉配置行作为主要开关；
- 禁止让 `base/` 基础模块依赖可选模块。

## 5. 代理模块

入口 `modules/nixos/network/proxy.nix`：

```nix
modules.network.proxy = {
  enable = true;
  backend = "clash-verge"; # clash-verge | dae | v2ray | sing-box
};
```

- 默认保留 Clash Verge Rev，保证网络可用；
- 其他后端通过同一总开关 + `backend` 选择，模块内有配置断言；
- 详细文档：`doc/PROXY.md`。

## 6. 主题与数据

`settings/theme.nix` 只包含纯数据（字体、字号、光标、Niri 颜色），通过
`specialArgs`/`extraSpecialArgs` 同时传给 NixOS 与 Home Manager。
不要在多个 app 模块中重复定义同一颜色/字体。

## 7. 多设备扩展方式

- 新增主机：以 `hosts/e490/` 为参照建立新目录，重新生成硬件配置，
  核对 `variables.nix`、硬件和功能开关；不要复制 E490 的磁盘 UUID、GPU 或打印机设置；
- 新增共享功能：在 `modules/nixos/{domain}` 或 `modules/home/{domain}` 中添加模块，
  在对应 `default.nix` 显式 import；
- 新增用户：在 `users/` 下新增身份与用户层开关模块，在 host 挂载；
- 当前单机不引入 flake-parts/haumea/Colmena；出现第二台主机、多系统或 output 膨胀时
  再评估，决策见 `doc/DECISIONS.md`。

当前 `flake.nix` 自动发现 `hosts/` 并生成 NixOS 输出，但独立
`homeConfigurations.e490` 使用固定的 `users/drinkto`，`mkHome` 的 host 参数尚未参与选择。
新增第二台主机或独立 Home Manager 用户时，须同步建立明确的 host/user 映射，
并扩展 eval checks；详见 `doc/BACKLOG.md`。

## 8. 检查与文档

本地/CI 统一检查：

```bash
nix flake check --show-trace
nixos-rebuild build --flake .#e490
```

`nix flake check` 包含：

- `formatting`：alejandra 格式；
- `eval-tests`：hostName、默认 Niri、DMS Greeter/greetd、代理默认、stateVersion、DMS 等不变量；
- `niri-config`：生成的 Niri 配置通过 `niri validate`；
- `statix`/`deadnix`：Nix 静态检查。

升级和临时方案分别记录在 `doc/UPGRADE.md`、`doc/WORKAROUNDS.md`。
