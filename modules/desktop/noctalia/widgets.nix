let
  # 登录框共用的外观，其余属性按屏幕设置。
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
      desktop-widget-0000000000000001 = {
        box_height = 0.0;
        box_width = 0.0;
        cx = 1806.25;
        cy = 107.75;
        output = "DP-1";
        placement_height = 1080.0;
        placement_width = 1920.0;
        rotation = 0.0;
        type = "clock";
      };
      desktop-widget-0000000000000002 = {
        box_height = 96.0;
        box_width = 192.0;
        cx = 1796.5;
        cy = 220.0;
        output = "DP-1";
        placement_height = 1080.0;
        placement_width = 1920.0;
        rotation = 0.0;
        type = "weather";
      };
      desktop-widget-0000000000000003 = {
        box_height = 0.0;
        box_width = 0.0;
        cx = 227.0;
        cy = 982.0;
        output = "DP-1";
        placement_height = 1080.0;
        placement_width = 1920.0;
        rotation = 0.0;
        type = "media_player";
      };
    };
  };
  lockscreen_widgets = {
    enabled = true;
    schema_version = 2;
    widget_order = [
      "lockscreen-widget-0000000000000002"
      "lockscreen-login-box@DP-1"
      "lockscreen-login-box@HDMI-A-1"
      "lockscreen-widget-0000000000000001"
      "lockscreen-widget-0000000000000003"
      "lockscreen-widget-0000000000000004"
    ];
    grid = {
      cell_size = 16;
      major_interval = 4;
      visible = true;
    };
    widget = {
      "lockscreen-login-box@DP-1" = {
        box_height = 196.0;
        box_width = 810.0;
        cx = 960.0;
        cy = 750.0;
        output = "DP-1";
        placement_height = 1080.0;
        placement_width = 1920.0;
        rotation = 0.0;
        type = "login_box";
        settings = loginBoxSettings;
      };
      "lockscreen-login-box@HDMI-A-1" = {
        box_height = 196.0;
        box_width = 784.0;
        cx = 627.0;
        cy = 538.0;
        output = "HDMI-A-1";
        placement_height = 720.0;
        placement_width = 1280.0;
        rotation = 0.0;
        type = "login_box";
        settings = loginBoxSettings;
      };
      lockscreen-widget-0000000000000001 = {
        box_height = 224.0;
        box_width = 448.0;
        cx = 960.0;
        cy = 332.0;
        output = "DP-1";
        placement_height = 1080.0;
        placement_width = 1920.0;
        rotation = 0.0;
        type = "clock";
        settings = {
          background_opacity = 0.0;
          clock_style = "digital";
          format = "{:%H:%M}";
        };
      };
      lockscreen-widget-0000000000000002 = {
        box_height = 80.0;
        box_width = 736.0;
        cx = 944.0;
        cy = 436.0;
        output = "DP-1";
        placement_height = 1080.0;
        placement_width = 1920.0;
        rotation = 0.0;
        type = "clock";
        settings = {
          background_opacity = 0.0;
          center_text = true;
          clock_style = "digital";
          format = "{:%Y-%m-%d}";
        };
      };
      lockscreen-widget-0000000000000003 = {
        box_height = 224.0;
        box_width = 448.0;
        cx = 640.0;
        cy = 152.0;
        output = "HDMI-A-1";
        placement_height = 720.0;
        placement_width = 1280.0;
        rotation = 0.0;
        type = "clock";
        settings = {
          background_opacity = 0.0;
          clock_style = "digital";
          format = "{:%H:%M}";
        };
      };
      lockscreen-widget-0000000000000004 = {
        box_height = 80.0;
        box_width = 736.0;
        cx = 640.0;
        cy = 264.0;
        output = "HDMI-A-1";
        placement_height = 720.0;
        placement_width = 1280.0;
        rotation = 0.0;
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
