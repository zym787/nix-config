# NixOS 维护手册

> 面向本仓库的日常维护、上手操作和故障排查。
> 改配置前先读 `AGENTS.md`、`doc/ARCHITECTURE.md`；升级流程见 `doc/UPGRADE.md`，
> 临时方案见 `doc/WORKAROUNDS.md`；后续计划见 `doc/BACKLOG.md`。

---

## 1. 当前实例

| 项目 | 值 |
| :--- | :--- |
| 主机 | `e490`（Lenovo E490，i7-8565U，24G 内存） |
| 用户 | `drinkto` |
| 桌面 | Niri + DMS + DMS Greeter + Steam 会话；GNOME/KDE/Hyprland 通过 enable 开关启用 |
| 引导 | systemd-boot，保留 10 个代际 |
| 文件系统 | Btrfs：`root` / `home` / `nix` 子卷，zstd |
| 蓝牙 | Realtek RTL8822BE，BlueZ + `bluetoothctl` |
| 打印/扫描 | Brother DCP-7057，CUPS + brlaser；`ipp-usb` 同时启用 sane |
| 代理 | 默认 Clash Verge Rev（Mihomo，TUN）；可选 dae / v2ray / sing-box |
| 性能 | zram、`vm.swappiness=10`、fstrim、PPD balanced；不使用 thermald |

---

## 2. 目录与职责

```text
flake.nix                  inputs / outputs / checks / devShell / nixConfig
settings/                  substituters、permittedInsecurePackages、theme 数据
hosts/e490/                主机入口、硬件、GPU、打印、hostName、系统功能开关
users/drinkto/             用户身份、stateVersion、用户层开关
modules/nixos/             系统级模块：base / desktop / gaming / network / input / system
modules/home/              用户级模块：base / agents / apps / desktop / input / system
doc/                       架构、升级、代理、workaround、桌面文档、历史记录
doc/desktops/              KDE/GNOME/Niri/Hyprland/Steam 分桌面文档
```

新增内容放哪里：

| 内容 | 位置 |
| :--- | :--- |
| 系统服务 / 内核 / 网络 | `modules/nixos/<domain>/<name>.nix`，在 `modules/nixos/default.nix` 显式 import，主机设置 `modules.*.enable` |
| 用户级程序配置 | `modules/home/`（基础在 base，可选软件在 apps/desktop） |
| 全局变量 / 主题 | `settings/default.nix`、`settings/theme.nix` |
| 软件包 | 对应模块自己管理；基础包在 `modules/home/base/packages.nix` 或 `modules/nixos/base/packages.nix` |
| 新主机 | 参照 `hosts/e490/` 建新目录，重新生成硬件配置并核对主机专属设置；flake 自动发现 |
| 新用户 | 复制 `users/drinkto/`，改 username，在主机入口挂载 |

---

## 3. 上手流程

```bash
cd ~/Documents/nixos

# 1. 先确认现状并阅读 AGENTS.md / doc/ARCHITECTURE.md / doc/UPGRADE.md
git status --short --branch
nix flake check --no-build --show-trace
nixos-rebuild build --flake .#e490

# 2. 新建分支，改配置
git switch -c feat/<topic>

# 3. 格式化 + 完整验证；新增文件先按实际路径暂存，供 flake 读取
nix fmt .
nix flake check --show-trace
nixos-rebuild build --flake .#e490

# 4. 只暂存本次负责的文件，并核对暂存区
git diff --cached
git commit -m "feat(scope): subject"
```

上面两处暂存步骤用 `git add -- 实际/文件路径` 执行；不要把尖括号占位符
原样复制到 shell，也不要用 `git add -A` 收入其他 agent 的改动。

切换：

```bash
sudo nixos-rebuild switch --flake .#e490
```

回滚：

```bash
sudo nixos-rebuild switch --rollback
# 或 git revert / git switch main
```

> **重要**：新建 `hosts/`、`users/`、`modules/` 文件后如果不 `git add`，
> `nixos-rebuild --flake` 可能看不到这些文件。

### 3.1 Git pre-commit

仓库自带 `.githooks/pre-commit`，首次 clone 后启用：

```bash
git config core.hooksPath .githooks
```

钩子行为：

1. 只对暂存区的 `.nix` 文件执行 `nix fmt`；
2. 格式化后自动 `git add`；
3. 执行 `nix flake check --no-build`，只做评估，不构建系统闭包。

没有 Nix 改动的提交（例如只改 Markdown）会跳过。

注意：如果对同一个 `.nix` 文件做了“部分暂存”，钩子会格式化整个文件并
`git add` 整个文件；建议按文件整体提交，或在提交前先处理好暂存区。

临时跳过 eval：

```bash
SKIP_NIX_CHECK=1 git commit -m "..."
```

**为什么不在 pre-commit 跑完整构建**：

- `nixos-rebuild build` 可能耗时数分钟、下载/构建大量包；
- 它依赖本机缓存/网络，失败原因常与本次改动无关；
- 完整构建是 `switch` 前的本地验证，不是每次提交的门槛；
- 把设备/主机名写进共享钩子会造成设备绑定。

### 3.2 CI 的职责

当前 GitHub Actions 运行：

```bash
nix flake check --show-trace --print-build-logs
nix eval --raw .#homeConfigurations.e490.activationPackage.drvPath
```

`nix flake check` 包含：

- 评估所有 `nixosConfigurations` / `homeConfigurations`；
- `formatting`：alejandra 格式检查；
- `eval-tests`：默认会话、DMS Greeter/greetd、代理默认、stateVersion、DMS 等配置不变量；
- `niri-config`：生成的 Niri 配置通过 `niri validate`；
- `statix` / `deadnix`：Nix 静态检查；
- 不 build 完整系统闭包，不部署、不绑定具体主机。

CI **不是 CD**。个人 NixOS 设备的部署需要 root、硬件、磁盘和本机密钥，
应由本人在设备上执行：

```bash
sudo nixos-rebuild build --flake .#e490
sudo nixos-rebuild switch --flake .#e490
```

如果以后确实需要 CI 构建验证，建议用 `workflow_dispatch` 手动触发，
并动态遍历 `nixosConfigurations`，不要写死 `e490`；不要自动部署到设备。

### 3.3 CI/CD 功能取舍

参考 8 份公开配置后的结论：**只有 Foundry 有完整 CI/CD**（Hydra 构建所有
host、binary cache、pull 自动升级）；大多数个人配置没有 GitHub Actions，
主要靠本地 `nixos-rebuild`。

| 功能 | 当前是否启用 | 说明 |
| :--- | :--- | :--- |
| flake eval + eval-tests | ✅ | 必选，能拦住大多数配置错误 |
| 格式检查 | ✅ | alejandra check |
| Niri 配置校验 | ✅ | `niri validate` 作为 flake check |
| statix/deadnix 静态检查 | ✅ | 已纳入 `nix flake check` |
| pre-commit | ✅ | 暂存文件格式化 + eval |
| 完整闭包构建 | ⬜ 本地 | `nixos-rebuild build`，不放进每次提交 |
| CI 自动 build | ⬜ 可选 | 多主机/有缓存时再加 |
| binary cache | ⬜ 可选 | 自建 Hydra/Cachix 才有意义 |
| CD / 自动部署 | ❌ | 笔记本不建议；需要 root/硬件/密钥 |
| 自动升级 | ❌ | 服务器可用 pull 模式；笔记本手动 switch |
| Hydra/self-hosted runner | ❌ | 单机配置过重 |

CI 的目的不是“证明能在你的设备上启动”，而是：

1. 防止 flake 评估失败；
2. 防止格式回退；
3. 给 PR/分支提供一个统一的检查结果；
4. 不接触设备、不持有部署密钥。

真正的“编译通过”由本地 `nixos-rebuild build` 完成；真正的部署由本地
`nixos-rebuild switch` 完成。CI 不应替代这两步。

---

## 4. 日常维护

### 4.1 更新

按 `doc/UPGRADE.md` 一次更新一个 input，完成 flake check 和 build 后，
由用户确认再 switch；`flake.lock` 不手动编辑。

- 不要用 Clash Verge GUI 的自更新；NixOS 包是只读的，更新走 nixpkgs。
- 更新后先 `build`，确认包/服务没有 breaking change，再 `switch`。

### 4.2 清理与代际

系统不启用按时间自动清理（`nix.gc.automatic = false`），避免一段时间不构建系统时代际过期被删。
建议每月手动清理一次，只保留最新 10 个系统代际：

```bash
sudo nix-env -p /nix/var/nix/profiles/system --list-generations
sudo nix-env -p /nix/var/nix/profiles/system --delete-generations +10
sudo nix-collect-garbage
```

`boot.loader.systemd-boot.configurationLimit = 10` 仅限制 systemd-boot 菜单条目，不负责删除 system profile 代际。

### 4.3 包变更检查

```bash
# 迁移/改包前后对比，避免漏包
nix eval --json .#nixosConfigurations.e490.config.environment.systemPackages \
  --apply 'ps: map (p: p.name) ps' | jq -S 'sort'
nix eval --json .#nixosConfigurations.e490.config.home-manager.users.drinkto.home.packages \
  --apply 'ps: map (p: p.name) ps' | jq -S 'sort'

# 看闭包变化
nix store diff-closures /run/current-system ./result
```

---

## 5. 故障排查

### 5.1 Nix / flake

| 现象 | 原因 | 处理 |
| :--- | :--- | :--- |
| `does not provide attribute 'nixosConfigurations.xxx'` | attr 名写错 | `nix flake show`，当前只有 `e490` |
| `undefined variable 'settings'` | 拆模块早于 flake 传参 | 先改 flake `specialArgs`，再拆模块 |
| `path ... does not exist` | 旧文件已删但仍 import | 全局搜 import，按依赖顺序删 |
| 新文件不生效 | flake 只认 git 跟踪文件 | `git add -- 实际/文件路径` 后再 build |
| `The option ... does not exist` | 系统级/用户级层级错 | 查 search.nixos.org / HM options |
| `Refusing to evaluate package ... insecure` | 包被标记不安全 | 加 `permittedInsecurePackages` 并注释；卸载后删除 |
| `nix flake check` 里 formatter 报错 | `formatter` 不是按 system 索引 | 用 `formatter.${system} = ...` |
| `unknown flake output 'nixConfig'` | `nixConfig` 写进 outputs | 放到顶层 |

### 5.2 systemd / 桌面

**kde-baloo ordering cycle**

- 不要覆盖上游 `kde-baloo.service`。
- baloo 包自带正确 unit，包含 `After=plasma-workspace.target`。
- 自定义 unit 缺这个排序会形成 loop，服务被 systemd 删除。
- 检查：

```bash
systemctl --user status kde-baloo.service --no-pager
journalctl --user -b --no-pager | grep -i 'ordering cycle'
balooctl6 status
```

**KDE 蓝牙 QML 模块缺失**

现象：

```text
module "org.kde.plasma.private.bluetooth" is not installed
module "org.kde.bluezqt" is not installed
```

原因：

- Plasma 6 的 NixOS 模块在 `hardware.bluetooth.enable = true` 时会自动把
  `bluedevil` / `bluez-qt` 加到 **系统** 包。
- 如果又在 `home.packages` 加 `kdePackages.bluedevil`，会出现重复的 QML 路径，
  运行中的 plasmashell 还可能保留旧环境。

处理：

1. 不要在 home 里重复装 `kdePackages.bluedevil`。
2. 切换后重启 plasmashell 或注销重新登录：

```bash
systemctl --user restart plasma-plasmashell.service
# 或注销重新登录
```

3. 确认系统 QML 路径存在：

```bash
ls /run/current-system/sw/lib/qt-6/qml/org/kde/bluezqt/
ls /run/current-system/sw/lib/qt-6/qml/org/kde/plasma/private/bluetooth/
```

### 5.3 打印 / 扫描

- `services.ipp-usb` 不只是 IPP 打印，它还会启用 `services.printing` 和 `hardware.sane`。
  **关闭 ipp-usb 会同时关闭 sane/skanpage 扫描功能**。
- DCP-7057 驱动：`brlaser` 优先，Brother 官方/`gutenprint` 作为备选。
- avahi obsolete 警告来自 ipp-usb 内部仍设置旧的 `services.avahi.publish.*`。
  当前用 `lib.mkForce null` 清空旧选项，再设置 `services.avahi.settings.publish.*`。
- 检查：

```bash
lpstat -p
lpstat -v
systemctl status ipp-usb --no-pager
scanimage -L
```

打印机显示 `disabled ... Unplugged or turned off` 时先检查 USB/电源，不是配置问题。

### 5.4 代理（默认 Clash Verge；可选 dae / v2ray / sing-box）

代理总开关和后端选择在 `modules/nixos/network/proxy.nix`，默认
`backend = "clash-verge"`，保证开箱可用。可选后端和切换步骤见
[`doc/PROXY.md`](PROXY.md)。下面主要记录默认 Clash Verge 的 DNS/运行态维护。

#### 结构

- NixOS 只管理包、service、capabilities：`modules/nixos/network/proxy.nix`。
- Clash Verge 的应用状态在：

```text
~/.local/share/io.github.clash-verge-rev.clash-verge-rev/
├── verge.yaml               # GUI 设置（TUN、自动更新、自启等）
├── config.yaml              # 当前基础配置
├── clash-verge.yaml         # 生成的运行配置
├── dns_config.yaml          # Clash Verge 的全局 DNS 覆写
└── profiles/
    ├── Merge.yaml           # 全局 merge
    └── <uid>.yaml           # 机场订阅 profile
```

**不要只改 `clash-verge.yaml`**：它会在 Clash Verge 重启时被重新生成。

#### DNS 分层：谁改了 DNS？

先把四层 DNS 分开：

| 层 | 位置 | 谁管理 | 作用 |
| :--- | :--- | :--- | :--- |
| 系统 DNS | `/etc/resolv.conf`、NetworkManager | NixOS/路由器 | 普通系统解析 |
| 机场 profile DNS | `profiles/<uid>.yaml` 的 `dns:` | 机场订阅 | 机场自己的解析策略，例如节点域名专用 DoH |
| Clash Verge 全局 DNS | `dns_config.yaml` | Clash Verge GUI | “DNS 覆写”开启时覆盖 profile 的 DNS |
| 运行时 DNS | `clash-verge.yaml` 的 `dns:` | Clash Verge 生成 | mihomo 实际加载的配置 |

关键点：

- **订阅可以携带 DNS 配置**（`nameserver`、`nameserver-policy`、`proxy-server-nameserver` 等），
  但订阅更新不会改 `/etc/resolv.conf`。
- Clash Verge 的 `verge.yaml` 里 `enable_dns_settings: true` 时，
  它用自己的 `dns_config.yaml` 做全局覆写；默认的 `nameserver-policy: {}`
  会盖掉机场 profile 里的 `nameserver-policy`。
- 典型故障：机场 profile 为自定义节点域名配置了专用 DoH；Clash Verge
  全局 DNS 把它覆盖成空策略，并让 `proxy-server-nameserver` 走通用公共
  DNS，结果节点域名被解析到无关或过期地址，导致 TCP 超时。
- GUI 里保存 DNS 设置、切换“DNS 覆写”、应用升级/迁移、或重新导入 profile，
  都可能重写 `dns_config.yaml`；所以修好后仍要在订阅更新时复查。
- 如果机场更换了 DoH 地址/令牌，需要把新 profile 的
  `dns.nameserver-policy` 重新同步到 `dns_config.yaml` 和 `Merge.yaml`。
- 只设置 `nameserver-policy` 还不够；代理节点域名解析还受
  `proxy-server-nameserver` 影响，两者要一起配置。

**推荐做法（当前配置）**：在 Clash Verge 中关闭 **DNS 覆写**
（`verge.yaml` 的 `enable_dns_settings: false`），让订阅 profile 自己的
`dns:` 生效。实测：

- profile DNS 监听 `127.0.0.1:5335`，TUN 仍然正常；
- `nameserver-policy` 自动随订阅更新，不需要手动复制 DoH token；
- 代理节点、TUN 直连、7897 混合端口都正常。

只有在必须使用 Clash Verge 全局 DNS 时，才需要把机场 policy 复制到
`dns_config.yaml` / `Merge.yaml`。否则不建议开启覆写，因为它会多一层覆盖，
也是此类故障的直接原因。

#### 应用配置的持久性与 NixOS 管理边界

- `verge.yaml`、`config.yaml`、`dns_config.yaml`、`profiles/Merge.yaml`
  都是 Clash Verge 的应用数据，不是 NixOS 声明式配置。
- 普通 `nixos-rebuild switch` **不会**重置节点、模式、TUN、DNS 覆写；
  唯一会被 Home Manager activation 改的是 `auto_check_update`。
- Clash Verge 升级、重置设置、重新导入 profile、或清理应用数据，可能重写
  `dns_config.yaml` / `Merge.yaml`；重装系统时如果保留 `/home`，这些文件会保留；
  如果清空家目录/新用户，则会丢失。
- 手动编辑 `dns_config.yaml` / `Merge.yaml` 只对当前应用数据有效，不是永久的
  NixOS 配置；订阅更新后要复查，应用升级后也可能失效。
- NixOS 没有原生的 Clash Verge DNS/节点/模式选项。可以写 Home Manager
  activation 或 systemd user service 去改应用文件，但应用运行时会重写，
  且把机场 DoH token 放进 Nix store 会泄露给所有本机用户，不建议。
- 因此当前策略是：NixOS 管包、service、capabilities；DNS/节点/模式交给
  Clash Verge 和订阅 profile；维护手册记录检查方法。

检查命令（不要公开输出 token）：

```bash
cd ~/.local/share/io.github.clash-verge-rev.clash-verge-rev

# 机场 profile 里的 DNS 策略
yq '.dns."nameserver-policy"' profiles/<uid>.yaml

# Clash Verge 的全局覆盖
yq '."nameserver-policy", ."proxy-server-nameserver"' dns_config.yaml

# 运行时实际值
yq '.dns."nameserver-policy", .dns."proxy-server-nameserver"' clash-verge.yaml
```

#### 常见问题：节点测速全 timeout，但 Android/flclash 正常

典型现象：

- 机场 profile 的 `nameserver-policy` 使用机场自己的 DoH 解析节点域名。
- Clash Verge 的 `dns_config.yaml` 默认 `nameserver-policy: {}`，
  并让 `proxy-server-nameserver` 走通用公共 DNS。
- 结果节点域名被解析到无关或过期地址，TCP 全部超时。
- 这不是机场节点失效；其他使用 profile 自带 DNS 策略的客户端通常正常。

处理（推荐顺序）：

1. 先关闭 Clash Verge 的 DNS 覆写，让机场 profile 的 `dns:` 生效。
2. 重启 Clash Verge，验证节点延迟、TUN 和 7897 混合端口。
3. 如果必须保留 DNS 覆写，再从机场 profile 复制 `dns.nameserver-policy`
   到 `dns_config.yaml` / `profiles/Merge.yaml`，并把
   `proxy-server-nameserver` 改为机场提供的 DoH 列表。
4. 重启 Clash Verge，检查 `clash-verge.yaml` 里实际生效的 `dns.listen`
   和 `nameserver-policy`。

排查命令：

```bash
# Clash API（secret 在 clash-verge.yaml，不要贴到公开日志）
curl -s -H "Authorization: Bearer $SECRET" http://127.0.0.1:9097/configs | jq '{mode, tun: .tun.enable}'

# 节点测速
curl -s -H "Authorization: Bearer $SECRET" \
  "http://127.0.0.1:9097/proxies/<urlencoded-node>/delay?url=http%3A%2F%2Fwww.gstatic.com%2Fgenerate_204&timeout=5000"

# 混合端口测试
curl -x http://127.0.0.1:7897 -I https://www.google.com

# 直连/TUN 测试
curl -I https://www.google.com
```

#### 模式 vs 代理组

- `mode: rule` 才是规则模式；`direct` 会把所有请求直连。
- “规则代理组”是代理组选择，不等于模式。
- 日志出现 `using DIRECT` 先检查 `mode`，不要先怀疑节点。
- GUI 的 TUN/模式状态会覆盖手改的生成配置；持久化要在 GUI 中设置，
  或在应用停止时改 `verge.yaml` / `config.yaml` 后重启。

#### GUI 操作边界

正常使用 GUI 不会破坏 NixOS 配置；NixOS 只管理包、service、capabilities，
不管理节点、模式、TUN、订阅等运行态。

| GUI 操作 | 安全性 | 说明 |
| :--- | :--- | :--- |
| 切换节点 | 安全 | 选择会持久化（`store-selected: true`），`nixos-rebuild` 不会重置 |
| 切换代理组为 DIRECT | 安全 | 只影响匹配到该组的流量；适合“部分流量直连” |
| 切换模式 rule/direct | 安全 | `direct` 是全局直连，不是只让某个软件直连 |
| 开/关 TUN | 安全 | TUN 关闭后混合端口 7897 仍可用；NixOS 的 capabilities 保留 |
| 开/关系统代理 | 安全 | 与 FoxyProxy 二选一，避免双重代理 |
| 检查更新/自动更新 | 会被 GUI 覆盖 | NixOS activation 只做 best-effort；更新走 `nix flake update` |
| **DNS 覆写** | **建议关闭** | 关闭后使用机场 profile DNS；开启时可能重写 `dns_config.yaml`，覆盖机场 `nameserver-policy` |

选择性直连的建议：

- 只让某类流量直连：保持 `mode: rule`，把对应代理组设为 `DIRECT`，
  或用规则（`PROCESS-NAME`/`DOMAIN-SUFFIX`）指向 `DIRECT`。
- 临时完全关闭代理：模式改 `direct`，并关闭 TUN/系统代理；
  FoxyProxy 也要关掉或切到 direct，否则浏览器仍会连 7897。
- 不要用全局 `direct` 来“只让某个软件直连”，那会让所有流量直连。

#### TUN / DNS 权限

- TUN 需要 mihomo 监听 53 做 DNS 接管。
- NixOS 的 `programs.clash-verge` 模块默认 `CapabilityBoundingSet` 不含
  `CAP_NET_BIND_SERVICE`，会出现：

```text
Start DNS server(TCP/UDP) error: listen :53: bind: permission denied
```

- 当前 `modules/nixos/network/proxy.nix` 已补：

```nix
systemd.services.clash-verge.serviceConfig = {
  CapabilityBoundingSet = [ "CAP_NET_BIND_SERVICE" ];
  AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
};
```

- 节点不可用时先关 TUN，避免全系统断网。
- 需要时设置 `routing-mark`，避免核心出站流量回环。

#### 版本提示

- NixOS 包版本由 nixpkgs 决定；GUI 提示的 v2.5.8 不代表 NixOS 仓库已更新。
- 不要用 GUI 自更新覆盖 Nix store；更新走：

```bash
nix flake update nixpkgs
sudo nixos-rebuild switch --flake .#e490
```

- 自动检查更新已通过 Home Manager activation 尽力关闭；GUI 里再次打开则以 GUI 为准。

#### Wayland 下标题栏按钮失效

这是 **Tauri 在 Linux Wayland 下的系统标题栏上游 bug**，不是所有
X11 窗口的问题；当前 Clash Verge 是原生 Wayland，不走 XWayland。

优先修复（官方做法）：

```text
Clash Verge → 设置 → 界面设置 → 关闭“优先使用系统标题栏”
```

关闭后会改用应用自绘标题栏，最小化/最大化/关闭按钮由 Tauri 自己处理。
临时验证可以双击标题栏触发一次最大化/还原，按钮通常会恢复；但要从根本
避免，还是关闭系统标题栏。

当前用户状态文件已设为自绘标题栏：

```text
~/.config/io.github.clash-verge-rev.clash-verge-rev/window_state.json
~/.config/io.github.clash-verge-rev.clash-verge-rev/.window-state.json

"main": { "decorated": false }
```

如果以后升级/重置后又出现，先在 GUI 关闭上述选项，再重启 Clash Verge。
只有在自绘标题栏也异常时，才考虑临时用 `GDK_BACKEND=x11` 验证；不要把
它设为全局环境变量。

#### 安全

- `profiles.yaml`、机场订阅 URL、DoH token、代理密码都在用户目录，
  不能提交到 git，也不要贴到公开 issue。
- 备份应用配置时注意备份文件同样含敏感信息。

#### 隐私与敏感信息边界

- 不记录订阅 URL、DoH token、代理密码、Wi-Fi 密码、私钥、API key、
  个人域名或公网 IP；需要示例时使用占位符（如 `<provider-domain>`、`<public-doh>`）。
- 不把密钥/凭据写进 Nix store 或公开文档；需要可复现配置时使用仓库外路径、
  环境变量或专门的 secrets 管理。
- 个人设备/账号元数据（邮箱、SSH 公钥、磁盘 UUID、git 作者信息等）可能存在于
  配置文件或历史提交中；公开仓库前应自行评估是否需要使用 noreply 邮箱、
  私有部署分支或历史重写。文档本身不复制这些值。
- 审计命令：

```bash
# 历史里的常见凭据模式
git log --all -p | grep -iE 'password|passwd|secret|token|api[_-]?key|BEGIN .*PRIVATE KEY'

# 可疑文件名
git rev-list --objects --all | grep -Ei '\.(pem|key|env|p12|pfx|age)$|id_rsa|id_ed25519|secrets'

# 用 gitleaks 扫描全历史
nix run nixpkgs#gitleaks -- detect --source . --redact
```

### 5.5 性能 / 蓝牙

- zram：24G 内存的 25%，优先于磁盘 swap。
- `vm.swappiness=10`、`vm.vfs_cache_pressure=50`、`vm.dirty_*`。
- `fstrim.timer` 每周 TRIM。
- **E490 不启用 thermald**：`thinkpad_acpi dytc_lapmode` 会让它报
  `Unsupported cpu model or platform` 并退出。
- PPD 默认 balanced；临时高性能：

```bash
powerprofilesctl set performance
powerprofilesctl set balanced
```

- 蓝牙：`hardware.bluetooth.powerOnBoot = true`；Niri 下用 `bluetoothctl`（可选 GNOME 可用控制中心）。

### 5.6 Wayland / 触摸板 / 输入延迟

当前实际会话是 **Niri Wayland**（`niri` + DMS），不是 X11。
`services.xserver.enable` 用于 XWayland/X11 兼容；Niri 通过 `xwayland-satellite`
自动集成 XWayland，不需要手写 `DISPLAY`；DMS Greeter 本身运行在 Wayland 的 Niri 下。

输入法：

- fcitx5 + Rime，数据方案为雾凇拼音 `rime-ice`，用户配置在
  `~/.local/share/fcitx5/rime/default.custom.yaml`。
- Rime 的词库/方案由 `modules/nixos/input/fcitx5.nix` 的
  `fcitx5-rime.override { rimeDataPkgs = [ rime-ice rime-data ]; }` 提供。
- 切换或改了 Rime 配置后，如果方案没生效：
  - 在 fcitx5-configtool 里重新选择 Rime；
  - 或删除 `~/.local/share/fcitx5/rime/build` 后执行 `fcitx5-remote -r`，
    让 Rime 重新部署。
- 个人常用词可以加到 `~/.local/share/fcitx5/rime/custom_phrase.txt`
  （Rime 用户词库也会自动学习）。

触摸板：

- 设备：`Synaptics TM3471-020`（I2C/RMI4），内核已识别。
- 默认 Niri 会话下，输入配置在 `modules/home/desktop/niri.nix` 的 `input` 段：
  `tap`、`natural-scroll`、`dwt`、`accel-profile` 等。
- GNOME 可选启用时，入口是 **设置 → 鼠标和触摸板**；KDE 可选启用时，
  入口是 **系统设置 → 输入设备 → 触摸板**。
- `modules/nixos/desktop/libinput.nix` 里的 `services.libinput` 主要面向 X11/Xorg；
  Niri/KDE/GNOME Wayland 分别读取各自配置（Niri 直接读 libinput），
  不要误以为 NixOS 里的 `tapping/disableWhileTyping` 会覆盖 Niri。
- 如果“打字后不久点击无效”，Niri 下调整 `dwt`；GNOME/KDE 下先关闭桌面设置中的
  “打字时禁用触摸板”（Disable while typing）再测。

光标/图标主题：

- 如果鼠标指针变成**灰色方块**或只剩一个空框，通常是光标主题不存在。
- 旧配置可能仍保留 KDE 的 `breeze_cursors`/`breeze-dark`；停止使用 KDE 后
  这些主题不在桌面会话的 `XDG_DATA_DIRS` 中，Mutter/GTK/Xcursor 找不到
  光标文件，就会显示灰色方块。
- 当前由 `modules/home/base/appearance.nix` 统一设置 Adwaita：
  `home.pointerCursor` + `gtk` 会写入 `~/.icons/Adwaita`、
  `~/.icons/default/index.theme`、GTK settings.ini 和 dconf；Niri 和可选 GNOME
  都能找到 Adwaita。
- GNOME 下可立即恢复（Niri 需注销/重新登录或重载会话环境）：
  ```bash
  gsettings set org.gnome.desktop.interface cursor-theme 'Adwaita'
  gsettings set org.gnome.desktop.interface cursor-size 24
  gsettings set org.gnome.desktop.interface icon-theme 'Adwaita'
  ```
  部分 GTK/Flatpak 应用需要重启或注销。
- 检查：
  ```bash
  gsettings get org.gnome.desktop.interface cursor-theme
  gsettings get org.gnome.desktop.interface cursor-size
  ls -l ~/.icons/Adwaita/cursors/default
  ls -l ~/.icons/default/index.theme
  echo "$XCURSOR_THEME $XCURSOR_SIZE"
  ```
- 如果仍然异常，确认没有其他配置把主题改回未安装的 Breeze：
  ```bash
  dconf read /org/gnome/desktop/interface/cursor-theme
  grep -n -i cursor ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini
  ```

GNOME 扩展（仅启用 GNOME 时）：

- 默认 Niri 会话不启用 `modules.home.desktop.gnome.enable`，AppIndicator/kimpanel 不会安装或
  启用；Niri/DMS 下输入法继续使用系统 fcitx5 Wayland 前端。
- 可选 GNOME 由 `modules/home/desktop/gnome.nix` 的 `programs.gnome-shell.extensions`
  管理；需设置 `modules.home.desktop.gnome.enable = true;`，启用步骤见 `doc/desktops/gnome.md`。
- 扩展包使用 `pkgs.gnome51Extensions`（当前 GNOME Shell 51.1）；不要直接用
  联合集 `pkgs.gnomeExtensions`，升级时可能选到不兼容的版本。
- 启用 GNOME 时会启用：
  - `appindicatorsupport@rgcjonas.gmail.com`：顶栏显示后台应用/托盘图标；
  - `kimpanel@kde.org`：fcitx5 输入法面板（原手工安装，已迁移）。
- Home Manager 会同时安装包并写入 dconf `org.gnome.shell.enabled-extensions`；
  手工在 Extensions 应用里改启用状态会被下一次 activation 覆盖。
- 旧的用户级 kimpanel 目录会在 activation 时改名为
  `kimpanel@kde.org.manual-backup.<时间戳>`。
- 检查（启用 GNOME 后）：
  ```bash
  gnome-extensions list --enabled
  gsettings get org.gnome.shell enabled-extensions
  ```
- GNOME 顶栏默认没有系统托盘；后台应用图标依赖 AppIndicator 扩展，应用本身
  仍需实现 StatusNotifierItem/AppIndicator 或旧式 tray。

输入延迟/点击丢失：

- 外部鼠标是 `MicLink AiMouse`（USB 无线），旧 KDE/KWin 日志曾出现
  `event processing lagging behind by 46ms`。先换鼠标/换 USB 口对比，
  排除无线接收器/硬件问题；Niri 下查 `journalctl --user-unit niri -b`，
  DMS 相关查 `journalctl --user -b | grep -i -E 'dms|quickshell'`。
- `rtw88_8822be` 有大量 PCIe AER correctable 错误（本次检查约 19035 条）。
  这是 Realtek Wi-Fi 网卡的 PCIe/ASPM 问题，可能造成日志刷屏和偶发卡顿。
  可测试内核参数：

  ```nix
  boot.kernelParams = [ "pcie_aspm=off" ];
  ```

  代价是功耗可能略增；先确认问题是否与 Wi-Fi/PCIe 相关，再保留。
  如果错误持续且影响使用，检查网卡是否松动/更换网卡。
- Niri/DMS 当前在 Intel UHD 620 上运行；若有卡顿，先看 Niri 日志是否提示
  软件渲染/EGL 问题，并对比 DMS 与 bare Niri 的差异。
- 屏幕是 1920x1080 @ 60Hz，缩放 1.25；如仍觉得卡，可临时试 1.0 缩放
  或关闭部分桌面特效，以区分是缩放/特效还是输入设备问题。

### 5.7 GPU / Steam

硬件：

- Intel UHD 620（`i915`，主显示，`card1`）
- AMD Radeon 540X/550X（Lexa PRO，2GB，`amdgpu`，`card0`）

AMD Polaris 用内核 `amdgpu` + Mesa RADV，不需要安装闭源驱动。
当前 `hardware.graphics.enable32Bit = true`，并提供 64/32-bit
`vulkan-loader`；Steam/Proton 需要这部分。

独显使用：

```bash
switcherooctl list
switcherooctl launch -g 1 <程序>
```

Steam 游戏启动项：

```bash
DRI_PRIME=1 gamemoderun mangohud %command%
MESA_VK_DEVICE_SELECT=1002:699f gamemoderun mangohud %command%
```

- `DRI_PRIME=1`：OpenGL 走独显
- `MESA_VK_DEVICE_SELECT=1002:699f`：Vulkan 强制 AMD
- `gamemoderun`：GameMode 提升游戏优先级/CPU 策略
- `mangohud`：帧率/GPU 监控

验证：

```bash
vulkaninfo --summary
sensors
cat /sys/class/drm/card0/device/power_dpm_force_performance_level
cat /sys/class/drm/card0/device/pp_power_profile_mode
```

当前 AMD GPU 的 3D profile 是 `3D_FULL_SCREEN`，空闲约 4W。
不要为了“性能”盲目启用 `amdgpu.ppfeaturemask` 超频；笔记本散热有限。

Steam/gamescope：

- 已启用 NixOS 自带的专用 **Steam gamescope 会话**：
  - DMS Greeter 登录界面多一个 “Steam” 会话；
  - 进入后是 gamescope + Steam Big Picture；
  - 日常使用 Niri，工作和游戏环境分离。
- 首次使用先在 Niri 里完成 Steam 登录、Steam Play/Proton、下载、
  手柄和界面设置；配置对 Steam 会话共享。
- 普通桌面也可以按需使用 gamescope：

```bash
gamescope -W 1920 -H 1080 -f -r 60 -- gamemoderun mangohud %command%
```

性能监控：

- Steam 桌面版 Big Picture 没有 Steam Deck 的“性能”菜单；
  `programs.steam.gamescopeSession.env` 已设置 `MANGOHUD=1`，
  进入游戏后按 `Shift_R+F12` 切换 MangoHud。
- 只想给单个游戏开启时，把 `MANGOHUD=1 %command%` 放到启动项。
- MangoHud 已在 `programs.steam.extraPackages` 中，Steam FHS 内可见。

游戏白屏/黑屏：

- 先在 Niri 会话测试，排除 gamescope 因素。
- 2GB 独显不要用 Ultra/光追；Little Nightmares Enhanced Edition
  当前配置已改为 1280x720、Low、RT 关闭（原配置备份为
  `GameUserSettings.ini.bak-open`）。
- 启动项使用 `DRI_PRIME=1 MESA_VK_DEVICE_SELECT=1002:699f`，
  并加 `PROTON_LOG=1`；日志在 `~/steam-<appid>.log`。
- 仍白屏时换 Proton 版本（Experimental/9/10 或 GE），或在 Niri
  里用窗口模式 `-windowed -ResX=1280 -ResY=720` 测试。
- 低于推荐配置的游戏（本机 dGPU 只有 2GB 显存）可能无法稳定运行。

Wi-Fi：

- Steam 会话没有桌面 keyring/secret agent，NetworkManager 的 Wi-Fi
  密码必须是**系统级存储**；`psk-flags=1` 时无法自动连接。
- 检查/修复：

```bash
nmcli -g 802-11-wireless-security.psk-flags connection show '<Wi-Fi 名称>'
nmcli connection modify '<Wi-Fi 名称>' wifi-sec.psk-flags 0
nmcli connection up '<Wi-Fi 名称>'
```

- Steam Big Picture 的 Wi-Fi 菜单可能只显示 HTTP proxy 或灰色图标；
  只要系统连接已激活，网络实际可用。不要用 Steam 会话里的网络
  菜单重新配置 Wi-Fi。

Steam 下载/代理：

- Steam 流量走 Mihomo TUN；订阅规则里原本只对部分 Steam CDN 直连。
- 在订阅的规则编辑器 `prepend` 加入 Steam 下载 CDN 域名的 `DIRECT` 规则
  （具体域名以当前订阅/网络环境为准，不在文档中记录私人规则快照）。
- 修改后重启 Clash Verge 触发配置重建，确认 `clash-verge.yaml`
  顶部出现这些规则；商店/社区仍按订阅规则代理。
- 若下载仍慢，在 Steam 设置里更换下载区域，或临时切换节点对比。

退出/卡死：

- **“退出到桌面/切换到桌面”是 Steam Deck 的选项；专用会话没有
  桌面环境，选它不会回到 Niri。**
- 正确退出：Big Picture → Steam 按钮 → 电源 → **退出 Steam**。
- 无退出项或卡死：`Ctrl+Alt+F2` 到 TTY，登录后
  `loginctl list-sessions`、`loginctl terminate-session <id>`；
  或 `sudo systemctl restart display-manager`。
- gamescope 会话中 Steam UI 的滚动/文字乱码可在 Steam 设置里关闭
  “GPU accelerated rendering in web views”；仍不行时在 `steamArgs`
  加 `-cef-disable-gpu`（会降低部分 UI 流畅度）。
- 不想保留整个 Steam 游戏组合时，在 `hosts/e490/default.nix` 设置
  `modules.gaming.steam.enable = false;`；如果只保留 Steam 但关闭专用 gamescope 会话，
  可在 `modules/nixos/gaming.nix` 关闭 `gamescopeSession.enable`。

### 5.8 AppImage / Flatpak

对应模块：

- AppImage：`modules/nixos/system/appimage.nix`
- Flatpak：`modules/nixos/system/flatpak.nix`

AppImage：

```bash
command -v appimage-run
ls /proc/sys/fs/binfmt_misc | grep -i appimage
```

- 直接双击/执行前先 `chmod +x foo.AppImage`。
- binfmt 没有生效时，用 `appimage-run ./foo.AppImage`。
- FUSE/挂载失败时可临时：
  ```bash
  APPIMAGE_EXTRACT_AND_RUN=1 ./foo.AppImage
  ```

Flatpak：

```bash
flatpak --version
flatpak remotes --columns=name,url
systemctl status flatpak-flathub-cn.service --no-pager
systemctl --user status xdg-desktop-portal xdg-desktop-portal-gnome xdg-desktop-portal-gtk
```

默认使用上海交大 Flathub 镜像：

```text
https://mirror.sjtu.edu.cn/flathub
```

系统级 remote 由 `flatpak-flathub-cn.service` 维护；用户级 remote 由
Home Manager activation 修正。需要手工补一次时：

```bash
flatpak remote-add --user --if-not-exists flathub \
  https://mirror.sjtu.edu.cn/flathub/flathub.flatpakrepo
flatpak remote-modify --user --url=https://mirror.sjtu.edu.cn/flathub flathub
```

百度网盘已安装为用户级 Flatpak：

```bash
flatpak list --user --app | grep -i baidu
flatpak run com.baidu.NetDisk
```

- Flatpak 应用由 Flatpak 自己更新，NixOS 不会代管：
  ```bash
  flatpak update --user
  ```
- 应用数据在 `~/.var/app/<应用 ID>/`。
- 文件选择、剪贴板、截图异常时先查 XDG Portal；Niri 模块配置了
  `xdg-desktop-portal-gnome` + `xdg-desktop-portal-gtk`（`useNautilus = false`
  时文件选择器走 gtk）。
- 不要把 Flathub 的安装写进 `environment.systemPackages`，两者是不同体系。

### 5.9 编码 Agent / Starship

编码 agent（Codex / Claude Code / OpenCode）：

- 启用开关在 `users/drinkto/default.nix`，直接使用 Home Manager 官方
  `programs.codex.enable`、`programs.claude-code.enable`、`programs.opencode.enable`；
- 非敏感配置集中在 `modules/home/agents/`：
  - `codex.nix`：`programs.codex.mutableSettings` + 最小安全设置
    （`approval_policy = "on-request"`、`sandbox_mode = "workspace-write"`）；
  - `claude-code.nix`：`programs.claude-code.mutableSettings` + `theme = "dark"`，
    并安装 `claude-monitor`；
  - `opencode.nix`：在 `programs.opencode.enable` 为 true 时同时安装
    `opencode-desktop`；
- 使用命令：
  ```bash
  codex
  claude
  opencode
  opencode-desktop
  ```
- 登录态/API key（如 `~/.codex/auth.json`、`~/.claude/settings.json` 的 `env`）
  和 OpenCode 的 `~/.config/opencode` 插件/MCP 配置属于用户运行态数据，不能提交到
  仓库；需要认证时分别执行 `codex login`、`claude` 登录流程或使用现有用户配置；
- 包来自 flake input `llm-agents`（`github:numtide/llm-agents.nix`，上游每日更新），
  版本记录在 `flake.lock`；要升级 agent 工具时单独执行：
  ```bash
  nix flake update llm-agents
  nix flake check --show-trace
  nixos-rebuild build --flake .#e490
  ```
  不要在更新 agent 时顺带更新 nixpkgs，便于定位问题；
- 使用 Numtide 二进制缓存 `https://cache.numtide.com`（公钥在
  `settings/default.nix` / `flake.nix`），避免 Codex 等大闭包本地编译；
- 其它软件仍跟随 nixpkgs/nix flake update。

Starship：

- `modules/home/base/shell.nix` 配置了目录、git、Nix shell、命令耗时和右侧时间。
- zsh + oh-my-zsh 负责插件，starship 负责提示符。
- 改完执行：
  ```bash
  home-manager switch --flake ~/Documents/nixos#e490
  # 或 sudo nixos-rebuild switch --flake ~/Documents/nixos#e490
  ```
- 检查：
  ```bash
  starship --version
  echo $SHELL
  ```
- 如果用户首次运行 zsh 时生成了 `~/.zshrc`，Home Manager 默认不会覆盖它，
  会导致 Starship/oh-my-zsh 配置不生效。当前已设置
  `home-manager.backupFileExtension = "hm-backup"`，切换时会把原文件
  备份为 `.hm-backup`。Niri/Hyprland 配置文件也受同一机制保护。

### 5.10 桌面配置

当前默认：

```text
Niri + DMS（DMS Greeter 登录界面）
Steam（gamescope + Big Picture）
```

GNOME、KDE、Hyprland 默认关闭，通过系统/用户层 enable 开关控制：

- 系统开关：`hosts/e490/default.nix` 的 `modules.desktop.*.enable`
- 用户开关：`users/drinkto/default.nix` 的 `modules.home.desktop.*.enable`
- 系统模块：`modules/nixos/desktop/{niri,dms-greeter,gnome,kde,hyprland,libinput}.nix`
- 用户模块：`modules/home/desktop/{niri,gnome,hyprland}.nix`
- 通用外观：`modules/home/base/appearance.nix`、`settings/theme.nix`
- DMS：`users/drinkto/default.nix` 的 `programs.dank-material-shell`
- DMS Greeter：`modules/nixos/desktop/dms-greeter.nix`（greetd + `programs.dms-greeter`，
  compositor 为 Niri）；`hosts/e490/default.nix` 的 `programs.dms-greeter.configHome =
  "/home/drinkto"` 在 greetd 启动前同步 DMS 主题、壁纸和设置。

检查显示管理器：

```bash
systemctl status greetd --no-pager
journalctl -b -u greetd --no-pager
```

切换步骤：

```bash
nix flake check --show-trace
nixos-rebuild build --flake .#e490
sudo nixos-rebuild switch --flake .#e490
# 注销后在 DMS Greeter 会话菜单选择
niri validate -c ~/.config/niri/config.kdl
```

如果切换的是显示管理器（GDM ↔ DMS Greeter ↔ SDDM），`nixos-rebuild switch` 会跳过
重启当前运行中的 `display-manager.service`（日志显示 `NOT restarting ... display-manager.service`）。
切换后请重启系统，或从 TTY 执行 `sudo systemctl restart display-manager.service`；
否则可能在注销后停在 TTY1 控制台而没有新的登录界面。

详细文档：

- [桌面配置总览](desktops/README.md)
- [Niri + DMS](desktops/niri.md)
- [GNOME](desktops/gnome.md)
- [KDE](desktops/kde.md)
- [Hyprland](desktops/hyprland.md)
- [Steam](desktops/steam.md)

不要在运行时同时启动多个 compositor；切换桌面统一走注销/DMS Greeter。

---

## 6. 之前问题的共性经验

1. **先区分“声明式配置”和“应用运行态”**  
   NixOS 管包/服务/权限；Clash Verge、Niri/DMS、CUPS 的 GUI 状态在用户目录，
   改了生成文件不等于持久化。要找应用的源配置（`verge.yaml`、`dns_config.yaml`）。

2. **不要只看一个症状**  
   节点 timeout 可能是节点、DNS、TUN 路由、模式、代理组、订阅。  
   对比一个能用的客户端（Android/flclash）能快速定位是服务端还是本机。

3. **DNS 是透明代理的第一嫌疑**  
   `dig`/`getent` 看到 `198.18.x.x` 是 fake-ip，不代表真实解析；要看
   `nameserver-policy`、`proxy-server-nameserver` 和 mihomo DNS 日志。

4. **NixOS 模块会做“隐藏的依赖”**  
   `hardware.bluetooth.enable` 自动装 bluedevil/bluez-qt；  
   `services.ipp-usb` 自动启用 sane；`services.pipewire.pulse` 自动装 plasma-pa。  
   重复安装或盲目关闭会引入 QML/扫描问题。

5. **不要覆盖上游 systemd unit**  
   kde-baloo 的 ordering cycle 就是自定义 unit 缺 `After=plasma-workspace.target`。  
   优先用上游 unit；需要覆盖时先 `systemctl cat`/对比包内 unit。

6. **flake 只认 git 跟踪文件**  
   新建文件先 `git add`；否则 build 看不到，容易误判为路径错误。

7. **行为保持式迁移**  
   拆文件时对比 `home.packages` / `environment.systemPackages` 和闭包差异；
   先 build 再 switch；保留回滚代际。

8. **敏感信息不入库**  
   订阅 URL、DoH token、代理密码、SSH 私钥都不要进 git；  
   维护手册只记录路径和方法，不记录 token。

---

## 7. 常用检查清单

### 切换后

```bash
hostnamectl --static
systemctl --user status kde-baloo.service --no-pager
balooctl6 status
systemctl status bluetooth --no-pager
bluetoothctl show
zramctl
sysctl vm.swappiness vm.vfs_cache_pressure
systemctl status fstrim.timer --no-pager
powerprofilesctl get
lpstat -p
```

### 代理检查

```bash
systemctl status clash-verge --no-pager
systemctl show clash-verge -p CapabilityBoundingSet -p AmbientCapabilities
curl -x http://127.0.0.1:7897 -I https://www.google.com
curl -I https://www.google.com
```

### 配置体检

```bash
nix flake check --show-trace
nix fmt .
grep -rn "/nix/store/" --include="*.nix" .
grep -rn "TODO\|FIXME" --include="*.nix" .
```

---

## 8. 相关文档

- `doc/desktops/README.md`：桌面配置总览
- `doc/desktops/kde.md`、`gnome.md`、`niri.md`、`hyprland.md`、`steam.md`
- `doc/ARCHITECTURE.md`：架构与编码规则
- `doc/UPGRADE.md`：升级/验证/回滚流程
- `doc/WORKAROUNDS.md`：临时方案与移除条件
- `doc/PROXY.md`：代理后端配置与切换
- `doc/DECISIONS.md`：架构决策记录
- `doc/BACKLOG.md`：当前待办与后续改进
- `doc/GUIDE.md`：历史设计参考
- `AGENTS.md`：AI agent 操作指引
