let
  # 以横屏逻辑尺寸保存坐标，Noctalia 旋转时按内屏新尺寸重映射。
  onPanel =
    widget:
    {
      output = "eDP-1";
      placement_width = 1200.0;
      placement_height = 800.0;
      rotation = 0.0;
    }
    // widget;
  lockClock =
    format: widget:
    onPanel (
      {
        type = "clock";
        cx = 600.0;
        settings = {
          inherit format;
          background_opacity = 0.0;
          center_text = true;
          clock_style = "digital";
        };
      }
      // widget
    );
  widgets = gridSize: widget_order: widget: {
    inherit widget_order widget;
    enabled = true;
    schema_version = 2;
    grid = {
      cell_size = gridSize;
      major_interval = 4;
      visible = true;
    };
  };
in
{
  desktop_widgets =
    widgets 32
      [
        "desktop-widget-0000000000000001"
        "desktop-widget-0000000000000002"
        "desktop-widget-0000000000000003"
      ]
      {
        desktop-widget-0000000000000001 = onPanel {
          type = "clock";
          cx = 1056.0;
          cy = 104.0;
        };
        desktop-widget-0000000000000002 = onPanel {
          type = "weather";
          cx = 1056.0;
          cy = 208.0;
          box_width = 192.0;
          box_height = 96.0;
        };
        desktop-widget-0000000000000003 = onPanel {
          type = "media_player";
          cx = 230.0;
          cy = 700.0;
        };
      };

  lockscreen_widgets =
    widgets 16
      [
        "lockscreen-login-box@eDP-1"
        "lockscreen-widget-0000000000000001"
        "lockscreen-widget-0000000000000002"
      ]
      {
        "lockscreen-login-box@eDP-1" = onPanel {
          type = "login_box";
          cx = 600.0;
          cy = 552.0;
          box_width = 600.0;
          box_height = 196.0;
          settings = {
            layout = "regular";
            show_login_button = true;
            show_media = true;
            show_media_controls = true;
            show_session_buttons = true;
            show_weather = true;
          };
        };
        lockscreen-widget-0000000000000001 = lockClock "{:%H:%M}" {
          cy = 226.0;
          box_width = 360.0;
          box_height = 140.0;
        };
        lockscreen-widget-0000000000000002 = lockClock "{:%Y-%m-%d}" {
          cy = 320.0;
          box_width = 560.0;
          box_height = 58.0;
        };
      };
}
