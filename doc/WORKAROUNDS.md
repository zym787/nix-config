# Workarounds 与已知兼容项

这里记录临时方案、固定 revision、应用覆盖和已知限制。每一项都必须写明
**原因** 和 **移除条件**；升级时按“复查触发”检查，条件满足后删除。

状态：`active` = 仍需要；`removed` = 已删除（保留历史）。

| ID | 位置 / 内容 | 原因 | 移除条件 / 复查触发 | 状态 |
| :--- | :--- | :--- | :--- | :--- |
| WA-001 | `flake.nix` 中 `dms` 固定到 `5b54dafa61400c839cf62aad2baeff3cf7438bdd` | DMS 作为可选桌面 Shell 保留；固定可复现版本，避免 `nix flake update` 自动拉入未经验证的滚动更新 | 完全移除 DMS 选项时删除 input；仍保留时在 DMS 有稳定 release/tag 或完成验证后主动更新 rev，每次 DMS/nixpkgs 升级复查 | active |
| WA-002 | `modules/home/apps/ghostty.nix` 覆盖 `com.mitchellh.ghostty.desktop` 为直接 Exec | 官方 desktop 使用 `DBusActivatable=true`，旧 Ghostty 与 systemd 262 的 `Type=notify-reload`/SIGUSR2 不兼容，首次启动失败 | 当前 Ghostty 升级后去掉覆盖，确认 desktop 直接启动正常；Ghostty 或 systemd 升级时复查 | active |
| WA-003 | `modules/nixos/network/proxy.nix` 给 `clash-verge.service` 增加 `CAP_NET_BIND_SERVICE` | Clash Verge 的 Mihomo TUN DNS 需要监听 53；NixOS 模块的 capability bounding set 未包含该能力，会报 bind permission denied | nixpkgs 的 `programs.clash-verge` 模块自带 `CAP_NET_BIND_SERVICE`；nixpkgs 升级时复查 | active |
| WA-004 | `hosts/e490/printing.nix` 用 `lib.mkForce null` 清空旧 `services.avahi.publish.*` | `services.ipp-usb` 仍设置旧选项，NixOS 会报 obsolete warning | nixpkgs 的 ipp-usb 模块迁移到 `services.avahi.settings.publish.*`；nixpkgs 升级时复查 | active |
| WA-005 | `modules/home/desktop/gnome.nix` 使用 `pkgs.gnome51Extensions.*` | 当前 nixpkgs GNOME Shell 为 51；`gnomeExtensions` 联合集跨版本，容易选到不兼容版本 | GNOME/nixpkgs 升级到下一个 major 时检查扩展兼容性并同步换 `gnome5xExtensions`；扩展升级时复查 | active |
| WA-006 | `modules/nixos/system/flatpak.nix` 使用 `flatpak-flathub-cn` systemd oneshot 修正镜像 URL | 国内环境需要上海交大 Flathub 镜像；远端 URL 需要系统级确保，失败保留在 systemd/journal | 上游 NixOS Flatpak 模块支持镜像配置，或不再使用国内镜像；每次 flatpak/nixpkgs 升级时复查 | active |
| WA-007 | `flake.nix` 中 `dank-greeter` 固定到 `ce1cd4a3574a953670a843cc2be93e3466b01700` | DMS Greeter/dux-greeter 作为可选登录界面保留，与可选 DMS 配套；固定可复现版本，避免滚动更新与固定 rev 的 DMS 不兼容 | 完全移除 DMS Greeter 选项时删除 input；仍保留时在 DMS 与 greeter 有稳定 release/tag 或完成联合验证后主动更新 rev，每次 DMS/greeter/nixpkgs 升级复查 | active |

## 添加规则

新增 workaround 时：

1. 在对应代码处写清“为什么”；
2. 在本表新增一行，写清原因、移除条件和复查触发；
3. 不要在未记录的情况下修改 pinned input 或全局覆盖；
4. 移除时把状态改成 `removed`，并在提交信息中引用 ID。
