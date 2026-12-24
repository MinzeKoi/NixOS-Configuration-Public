{ pkgs, ... }:
let
  clocks = pkgs.gnome-clocks.overrideAttrs (previous: {
    # 上游只在创建窗口时初始化闹钟和计时器，服务模式还会在空闲时退出。
    postPatch = (previous.postPatch or "") + ''
      			substituteInPlace src/application.vala \
      				--replace-fail 'set_inactivity_timeout (10000);' '{
      					hold ();
      					ensure_window ().hide_on_close = true;
      				}'
      		'';
    postInstall = (previous.postInstall or "") + ''
      			printf '\nSystemdService=gnome-clocks.service\n' >> "$out/share/dbus-1/services/org.gnome.clocks.service"
      		'';
  });
in
{
  # ====== 时钟与后台提醒 ======
  home.packages = [ clocks ];

  systemd.user.services.gnome-clocks = {
    Unit = {
      Description = "GNOME 时钟后台提醒";
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      Type = "dbus";
      BusName = "org.gnome.clocks";
      ExecStart = "${clocks}/bin/gnome-clocks --gapplication-service";
      Restart = "on-failure";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
}
