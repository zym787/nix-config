# 代理配置

当前默认代理方案是 **Clash Verge Rev（Mihomo）**，因为它提供桌面 GUI、订阅管理、
系统代理和 TUN，是默认可用且不需要手写节点配置的方案。**Clash 默认保持启用**，
除非已经准备好替代方案配置，否则不要关闭它。

## 1. 统一开关

配置入口：`modules/nixos/network/proxy.nix`

```nix
# hosts/e490/default.nix
modules.network = {
  proxy.enable = true;
  proxy.backend = "clash-verge"; # clash-verge | dae | v2ray | sing-box
};
```

- `modules.network.proxy.enable`：总开关；
- `modules.network.proxy.backend`：四选一，默认 `"clash-verge"`；
- 同一时间只允许一个后端，避免 TUN/eBPF 与系统代理互相抢占；
- Clash 的详细运行选项在 `modules.network.proxy.clash-verge`；
- 用户级 Clash 自动更新关闭策略在 `modules/home/apps/clash-verge.nix`。

## 2. Clash Verge Rev（默认）

```nix
modules.network.proxy = {
  enable = true;
  backend = "clash-verge";
};
```

运行内容：

- `programs.clash-verge.serviceMode = true`
- `programs.clash-verge.tunMode = true`
- `programs.clash-verge.autoStart = true`
- `group = "wheel"`
- service 额外具备 `CAP_NET_BIND_SERVICE`，用于 TUN DNS 绑定 53 端口（见 `WORKAROUNDS.md` WA-003）。

订阅、节点、规则和 DNS 属于 Clash Verge 运行态，位于用户数据目录：

```text
~/.local/share/io.github.clash-verge-rev.clash-verge-rev/
```

检查：

```bash
systemctl status clash-verge --no-pager
```

如果 Clash Verge 界面按钮在 Wayland 下异常，按 `README.md` 中说明关闭系统标题栏选项。

## 3. dae

适合无 GUI、配置即代码的 eBPF 透明代理。启用前必须提供配置：

```nix
modules.network.proxy = {
  enable = true;
  backend = "dae";

  # 二选一：配置文件路径，或配置文本（文本会进入 Nix store）
  dae.configFile = "/etc/dae/config.dae";
  # dae.config = ''...'';
};
```

注意：

- `modules.network.proxy.backend = "dae"` 时，`dae.config` 和 `dae.configFile`
  必须且只能设置一个，否则 evaluation assertion 会失败；
- dae 需要内核 eBPF 支持，首次启用前先在终端测试：
  ```bash
  sudo dae validate -c /etc/dae/config.dae
  sudo dae run -c /etc/dae/config.dae
  ```
- 配置中的 `tproxy_port` 与 dae 模块打开防火墙的端口需一致（默认 `12345`）。

## 4. v2ray

适合已有 v2ray JSON 配置的客户端/代理节点场景：

```nix
modules.network.proxy = {
  enable = true;
  backend = "v2ray";

  # 二选一：JSON 路径或 Nix attrset
  v2ray.configFile = "/etc/v2ray/config.json";
  # v2ray.config = { ... };
};
```

- `v2ray.configFile` 和 `v2ray.config` 必须且只能设置一个；
- 不要把包含密钥/节点的 JSON 直接提交到仓库；优先用仓库外路径或后续接入 secrets 管理；
- v2ray 模块只注册 systemd service，是否需要 TUN/系统代理由你的 v2ray 配置和桌面设置决定。

## 5. sing-box

sing-box 支持多协议和 TUN，是另一个可选方案：

```nix
modules.network.proxy = {
  enable = true;
  backend = "sing-box";

  sing-box.settings = {
    # 完整配置结构见 https://sing-box.sagernet.org/configuration/
    log.level = "info";
    inbounds = [
      {
        type = "tun";
        tag = "tun-in";
        interface_name = "singbox-tun0";
        auto_route = true;
        strict_route = true;
      }
    ];
    outbounds = [
      {
        type = "direct";
        tag = "direct";
      }
    ];
  };
};
```

- `sing-box.settings` 不能为空，否则 evaluation assertion 失败；
- 不要把节点密码写进公开仓库；可以接 secret 文件或后续接入密钥管理；
- 从 Clash 切换前先执行 `nixos-rebuild build`，确认配置评估通过；切换后如无法联网，可通过系统代际回滚恢复 Clash。

## 6. 切换与回滚

推荐流程：

```bash
# 先改配置并只 build
nixos-rebuild build --flake .#e490

# 确认没有 evaluation 错误后切换
sudo nixos-rebuild switch --flake .#e490

# 检查服务
systemctl status clash-verge --no-pager        # Clash
systemctl status dae --no-pager                # dae
systemctl status v2ray --no-pager              # v2ray
systemctl status sing-box --no-pager           # sing-box
```

如果新后端无法联网：

```bash
sudo nixos-rebuild switch --rollback
```

或把 `modules.network.proxy.backend` 改回 `"clash-verge"` 后重新 build/switch。
Clash 的订阅/规则/缓存还在用户目录，回滚后可直接继续使用。
