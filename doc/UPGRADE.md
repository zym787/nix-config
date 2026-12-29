# 升级与维护手册

先在分支上验证和构建，用户确认后再切换。日常排错见[维护手册](MAINTENANCE.md)。多人共用工作区时由一人负责更新 `flake.lock`。

## 只改配置时

按路径暂存新增文件，再从仓库根目录验证。仅调整现有配置无需更新任何 input。最后一条在涉及用户环境时运行，可验证独立激活包的实际构建，不会应用配置或覆盖系统构建的 `result`。

```bash
git diff --check HEAD
nix flake check --show-trace
nixos-rebuild build --flake .#e490
nix build .#homeConfigurations.e490.activationPackage --no-link
```

## 1. 升级前

1. 核对工作区和当前代际。
   ```bash
   git status
   nix flake metadata
   nixos-rebuild list-generations | head
   ```
   若工作区已有他人改动，先确认文件归属并保留，不清理或覆盖。
2. 查看 `doc/WORKAROUNDS.md` 中当前 workaround 是否满足移除条件。
3. 阅读 NixOS / Home Manager / Niri / Noctalia（以及可选 DMS）的升级说明（至少检查 breaking changes）。
4. 先跑基线：
   ```bash
   nix flake check --show-trace
   nixos-rebuild build --flake .#e490
   nix_baseline=$(readlink -f result)
   ```

## 2. 更新顺序

在记录基线的同一终端中，每轮只选下面一项。完成验证后再为下一轮记录新基线。

| 目标 | 单次命令 | 应复查 |
| --- | --- | --- |
| 系统包与 Niri、Noctalia、Noctalia Greeter、GNOME | `nix flake update nixpkgs` | 模块弃用、包例外、桌面扩展、Noctalia 配置兼容性 |
| Home Manager | `nix flake update home-manager` | 共用的 nixpkgs、选项重命名、用户激活 |
| DMS（可选） | `nix flake update dms` | 先核对上游再修改固定 rev，见 WA-001 |
| DMS Greeter（可选） | `nix flake update dank-greeter` | 同上，另核对与 DMS 的兼容性，见 WA-007 |
| 编码工具 | `nix flake update llm-agents` | 独立版本与缓存，和系统包分轮验证 |

检查 `git diff -- flake.lock` 确认更新范围，留意传递依赖。每轮验证成功再继续。

```bash
nix flake check --show-trace
nixos-rebuild build --flake .#e490
nix build .#homeConfigurations.e490.activationPackage --no-link
nix store diff-closures "$nix_baseline" result
```

重点检查：

- NixOS 版本/模块弃用警告；
- Home Manager 选项重命名；
- Niri/Noctalia 配置语法与包版本（可选 DMS 也要复查）；
- `doc/WORKAROUNDS.md` 中的固定 rev/覆盖是否仍需要；
- 代理模块的 Clash/dae/v2ray/sing-box 选项是否仍兼容。

## 3. 应用与验证

构建通过并由用户确认后：

```bash
sudo nixos-rebuild switch --flake .#e490
```

> **切换显示管理器时**：如果本次修改更换了 DM（例如 GDM ↔ Noctalia Greeter ↔ DMS Greeter ↔ SDDM），
> `nixos-rebuild switch` 会记录 `NOT restarting ... display-manager.service`，
> 旧 DM 会话可能仍占用 VT/DRM；新服务虽然被启动，但 greeter 可能失败，注销后会停在
> TTY1 控制台（例如最后一行是 `Started Power Profiles daemon`）。切换 DM 后请直接
> 重启系统，或从 TTY 执行 `sudo systemctl restart display-manager.service`，并确认
> `systemctl status display-manager`、`loginctl list-sessions` 正常。

重启或注销后验证：

```bash
# 会话和显示管理器
systemctl status display-manager --no-pager
systemctl status greetd --no-pager

# Niri / Noctalia
niri validate -c ~/.config/niri/config.kdl
noctalia config validate
journalctl --user-unit=niri -b
pgrep -af noctalia
# 可选 DMS：pgrep -af dms

# 输入法与代理
fcitx5-remote
systemctl status clash-verge --no-pager
flatpak remotes --columns=name,url
```

如果代理切换到非 Clash 后端，先按 `doc/PROXY.md` 验证对应服务再切换，避免断网后无法下载构建依赖。

## 4. 回滚

```bash
# 回滚系统代际
sudo nixos-rebuild switch --rollback
```

代际回滚不修改 Git。需要撤销已提交的变更时，先确定对应提交，再用 `git revert` 并重新验证。以下数据通常需要单独恢复。

- `~/.config` 中应用自己写入的运行态配置；
- Flatpak 用户数据；
- Clash Verge 订阅/规则；
- Steam/游戏存档；
- 你在终端执行的手动命令。

Niri 配置和 Home Manager 文件由 `home-manager.backupFileExtension = "hm-backup"` 保护；如果冲突先检查同目录 `.hm-backup` 文件。

## 5. 定期维护

- 查看并清理旧 workaround；
- 检查 `nix flake check` 和 `nixos-rebuild build`；
- 检查 `nix.gc` 自动清理是否保留足够回滚代际（当前每月清理 90 天前代际）；
- 将可选的 `dms`、`dank-greeter` input 和 nixpkgs 中 Noctalia/Noctalia Greeter 等桌面组件的版本变更记录到 `doc/WORKAROUNDS.md` 或升级提交说明中；
- 编码 agent 包由 `llm-agents` input 提供，更新时只执行 `nix flake update llm-agents`，
  并与 nixpkgs 更新分开验证；
- 新增主机/用户前先确认 `hosts/` 与 `users/` 的边界，避免把主机专属配置写进公共模块。

## 6. CI 与本地检查

- CI 运行 `nix flake check --show-trace`，包含格式、eval tests、启用 Niri 时的配置校验和
  statix/deadnix 静态检查；
- 本地可用：
  ```bash
  just fmt
  just check
  just build e490
  just eval-config e490
  ```
- CI 不执行 `switch`，不修改真实设备；部署必须人工确认。
