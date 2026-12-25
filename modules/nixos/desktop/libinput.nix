# Xorg 输入偏好。Niri 的输入设置在 modules/home/desktop/niri.nix。
{
  services.libinput = {
    enable = true;

    mouse = {
      accelProfile = "adaptive"; # 自适应加速；"flat" 可关闭加速
      naturalScrolling = false; # 鼠标保持传统滚动方向
      middleEmulation = false; # 不用左右键模拟中键
    };

    touchpad = {
      naturalScrolling = true; # 类似 macOS 的自然滚动
      tapping = true; # 允许轻触点击
      tappingButtonMap = "lrm"; # 左/右/中键映射
      clickMethod = "clickfinger"; # 双指右键、三指中键
      accelProfile = "adaptive";
      disableWhileTyping = true; # 打字时禁用触控板
      scrollMethod = "twofinger"; # 双指滚动
    };
  };
}
