# 系统级基础工具：登录后、任何桌面之前就需要可用。
# 可选软件不要放这里，应该在对应 feature 模块中用 enable 开关管理。
{pkgs, ...}: {
  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    curl
    bash-completion
    firefox
    chromium
  ];
}
