let
  # 复用台式机登录框外观，坐标按笔记本内屏（1920x1080 @ 1.4x，逻辑尺寸 1371x771）适配。
  loginBoxSettings = {
    background_color = "surface_container";
    background_opacity = 0.88;
    background_radius = 12.0;
    center_password_text = false;
    input_opacity = 1.0;
    input_radius = 6.0;
    layout = "regular";
    show_caps_lock = true;
    show_keyboard_layout = true;
    show_login_button = true;
    show_media = true;
    show_media_controls = true;
    show_password_reveal = true;
    show_session_buttons = true;
    show_unlock_hint = true;
    show_weather = true;
  };
  onPanel =
    widget:
    {
      output = "eDP-1";
      placement_width = 1371.0;
      placement_height = 771.0;
      rotation = 0.0;
    }
    // widget;
in
{
  desktop_widgets = {
    enabled = true;
    schema_version = 2;
    widget_order = [
      "desktop-widget-0000000000000001"
      "desktop-widget-0000000000000002"
      "desktop-widget-0000000000000003"
    ];
    grid = {
      cell_size = 32;
      major_interval = 4;
      visible = true;
    };
    widget = {
      desktop-widget-0000000000000001 = onPanel {
        box_height = 0.0;
        box_width = 0.0;
        cx = 1257.0;
        cy = 104.0;
        type = "clock";
      };
      desktop-widget-0000000000000002 = onPanel {
        box_height = 96.0;
        box_width = 192.0;
        cx = 1247.0;
        cy = 212.0;
        type = "weather";
      };
      desktop-widget-0000000000000003 = onPanel {
        box_height = 0.0;
        box_width = 0.0;
        cx = 227.0;
        cy = 673.0;
        type = "media_player";
      };
    };
  };
  lockscreen_widgets = {
    enabled = true;
    schema_version = 2;
    widget_order = [
      "lockscreen-widget-0000000000000002"
      "lockscreen-login-box@eDP-1"
      "lockscreen-widget-0000000000000001"
    ];
    grid = {
      cell_size = 16;
      major_interval = 4;
      visible = true;
    };
    widget = {
      "lockscreen-login-box@eDP-1" = onPanel {
        box_height = 196.0;
        box_width = 680.0;
        cx = 685.5;
        cy = 535.0;
        type = "login_box";
        settings = loginBoxSettings;
      };
      lockscreen-widget-0000000000000001 = onPanel {
        box_height = 160.0;
        box_width = 400.0;
        cx = 685.5;
        cy = 236.0;
        type = "clock";
        settings = {
          background_opacity = 0.0;
          center_text = true;
          clock_style = "digital";
          format = "{:%H:%M}";
        };
      };
      lockscreen-widget-0000000000000002 = onPanel {
        box_height = 64.0;
        box_width = 600.0;
        cx = 685.5;
        cy = 328.0;
        type = "clock";
        settings = {
          background_opacity = 0.0;
          center_text = true;
          clock_style = "digital";
          format = "{:%Y-%m-%d}";
        };
      };
    };
  };
}
