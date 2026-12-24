{ inputs, lib, ... }:
{
  imports = [ inputs.codex-desktop-linux.homeManagerModules.default ];

  # ============ codex-desktop（ChatGPT Community）============
  # ChatGPT/Codex 桌面应用（社区重打包官方 Linux 包），三设备共享启用
  programs.codexDesktopLinux = {
    enable = true;
    linuxFeatures = [
      "tray-usage" # 托盘显示剩余用量
      "preferred-editor-file-links" # 单击在编辑器打开文件链接
      "persistent-status-panel" # /status 面板持久
      "ui-tweaks" # 视觉与交互定制
      "linux-performance-workarounds" # 渲染 workaround
      "mcp-helper-reaper" # 清理孤儿 MCP 进程
    ];
  };

  # ====== 三设备共用原生 Wayland 输入 ======
  # 绕开 XWayland 候选窗口反复显隐的路径，使用 niri 支持的 text-input-v3。
  # 启动器读取应用专用 flags 文件；参数优先于包内默认的 X11 后端，无需重打包。
  xdg.configFile."codex-desktop/electron-flags.conf" = {
    # 接管实机验证时手动创建的同名文件，避免阻塞整个 Home Manager 部署。
    force = true;
    # 显式拼接换行，避免 Nix 多行字符串将 tab 缩进写入启动参数。
    text = lib.concatStringsSep "\n" [
      "--ozone-platform=wayland"
      "--enable-wayland-ime=true"
      "--wayland-text-input-version=3"
      ""
    ];
  };
  # ==========================================================
}
