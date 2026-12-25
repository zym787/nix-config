# 升级与维护手册

本文件说明如何安全更新 NixOS、Home Manager 和自定义 input。原则是：
**先在分支上验证，再构建，再由用户确认 switch；失败可回滚。**

本页是升级命令的入口；日常故障排查见 `doc/MAINTENANCE.md`。
多 agent 同时工作时，更新 `flake.lock` 的任务由一位负责人独占，
其他 agent 可审查升级说明和构建结果，避免并发更新同一个 lock 文件。

## 1. 升级前

1. 确认工作区干净，记录当前代际：
   ```bash
   git status
   nix flake metadata
   nixos-rebuild list-generations | head
   ```
   若工作区已有他人改动，先确认文件归属并保留，不清理或覆盖。
2. 查看 `doc/WORKAROUNDS.md` 中当前 workaround 是否满足移除条件。
3. 阅读 NixOS / Home Manager / Niri / DMS 的升级说明（至少检查 breaking changes）。
4. 先跑基线：
   ```bash
   nix flake check --show-trace
   nixos-rebuild build --flake .#e490
   baseline=$(readlink -f result)
   ```

## 2. 更新顺序

在记录基线的同一终端中，每轮只选下面一项。完成验证后再为下一轮记录新基线。

```bash
# 1. 先更新 nixpkgs
nix flake update nixpkgs

# 2. 再更新 home-manager（它 follows nixpkgs）
nix flake update home-manager

# 3. dms / dank-greeter 是固定 rev 的 input，按需修改 flake.nix 中的 rev 后再更新
#    先查看上游变更，再更新 flake.lock 对应节点

# 4. 编码 agent（Codex / Claude Code / OpenCode）单独跟随 llm-agents（上游每日更新）
nix flake update llm-agents
```

每次更新后都执行：

```bash
nix flake check --show-trace
nixos-rebuild build --flake .#e490
nix eval --raw .#homeConfigurations.e490.activationPackage.drvPath
nix store diff-closures "$baseline" result
```

重点检查：

- NixOS 版本/模块弃用警告；
- Home Manager 选项重命名；
- Niri/DMS 配置语法与包版本；
- `doc/WORKAROUNDS.md` 中的固定 rev/覆盖是否仍需要；
- 代理模块的 Clash/dae/v2ray/sing-box 选项是否仍兼容。

## 3. 应用与验证

构建通过并由用户确认后：

```bash
sudo nixos-rebuild switch --flake .#e490
```

> **切换显示管理器时**：如果本次修改更换了 DM（例如 GDM ↔ DMS Greeter ↔ SDDM），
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

# Niri / DMS
niri validate -c ~/.config/niri/config.kdl
journalctl --user-unit=niri -b
pgrep -af dms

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

# 或回滚 git 提交后重新 build/switch
git revert <commit>
```

回滚会恢复系统/用户配置和代际，但不会恢复：
- `~/.config` 中应用自己写入的运行态配置；
- Flatpak 用户数据；
- Clash Verge 订阅/规则；
- Steam/游戏存档；
- 你在终端执行的手动命令。

Niri 配置和 Home Manager 文件由 `home-manager.backupFileExtension = "hm-backup"` 保护；如果冲突先检查同目录 `.hm-backup` 文件。

## 5. 定期维护

- 查看并清理旧 workaround；
- 检查 `nix flake check` 和 `nixos-rebuild build`；
- 如需清理旧代际，按 `doc/MAINTENANCE.md` 4.2 节手动保留最新 10 个（系统不自动清理）；
- 对 `dms`、`dank-greeter`、Niri、GNOME 等外部 input 的版本变更记录到 `doc/WORKAROUNDS.md` 或升级提交说明中；
- 编码 agent 包由 `llm-agents` input 提供，更新时只执行 `nix flake update llm-agents`，
  并与 nixpkgs 更新分开验证；
- 新增主机/用户前先确认 `hosts/` 与 `users/` 的边界，避免把主机专属配置写进公共模块。

## 6. CI 与本地检查

- CI 运行 `nix flake check --show-trace`，包含格式、eval tests、Niri 配置校验和
  statix/deadnix 静态检查；
- 本地可用：
  ```bash
  just fmt
  just check
  just build e490
  just eval-config e490
  ```
- CI 不执行 `switch`，不修改真实设备；部署必须人工确认。
