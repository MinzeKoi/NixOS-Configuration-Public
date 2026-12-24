{ ... }:
{
  programs.firefox.profiles.default.bookmarks = {
    force = true;
    settings = [
      {
        name = "工具栏";
        toolbar = true;
        bookmarks = [

          {
            name = "AI";
            bookmarks = [
              {
                name = "ChatGPT";
                url = "https://chatgpt.com/";
                keyword = "gpt";
              }
              {
                name = "Gemini";
                url = "https://gemini.google.com/";
                keyword = "g";
              }
              {
                name = "DeepSeek";
                url = "https://chat.deepseek.com/";
                keyword = "ds";
              }
              {
                name = "豆包";
                url = "https://www.doubao.com/chat/";
                keyword = "dz";
              }
              "separator"
              {
                name = "dsAPI";
                url = "https://platform.deepseek.com/usage";
                keyword = "dsapi";
              }
              {
                name = "mimoAPI";
                url = "https://platform.xiaomimimo.com/console/balance";
                keyword = "mimo";
              }
              # { name = "DeepTutor"; url = "http://127.0.0.1:3782/chat?dt_workspace="; keyword = "dt"; }
            ];
          }

          {
            name = "工具箱";
            bookmarks = [
              {
                name = "MetaCube";
                url = import ../../network/mihomo/metacube-url.nix;
                keyword = "m";
              }
              "separator"
              {
                name = "翻译";
                url = "https://cn.bing.com/translator?setlang=zh-cn";
                keyword = "fy";
              }
              "separator"
              {
                name = "小鹤音形码查询";
                url = "http://react.xhup.club/search";
                keyword = "xnhe";
              }
            ];
          }

          {
            name = "配置";
            bookmarks = [
              {
                name = "Nix";
                url = "https://search.nixos.org/packages";
                keyword = "nix";
              }
              {
                name = "NUR";
                url = "https://nur.nix-community.org/";
              }
              "separator"
              {
                name = "Niri";
                url = "https://docs.akass.cn/niri/Configuration%3A-Window-Rules.html";
                keyword = "niri";
              }
              {
                name = "Firefox";
                url = "about:config";
                keyword = "firefox";
              }
              "separator"
              {
                name = "Mermaid语法";
                url = "https://docs.min2k.com/zh/mermaid/intro/syntax-reference.html";
                keyword = "mermaid";
              }
            ];
          }

          "separator"
          {
            name = "163";
            url = "https://mail.163.com/";
            keyword = "163";
          }
          {
            name = "QQ邮箱";
            url = "https://mail.qq.com/";
            keyword = "q";
          }
          "separator"
          {
            name = "Git";
            url = "https://github.com/";
            keyword = "git";
          }
          {
            name = "文件";
            url = "https://szfilehelper.weixin.qq.com/";
            keyword = "we";
          }
          "separator"
          {
            name = "知网";
            url = "https://www.cnki.net/";
            keyword = "cnki";
          }
          "separator"
          {
            name = "阅读";
            url = "https://web.readest.com/library";
            keyword = "read";
          }
          "separator"
          {
            name = "Proton";
            url = "https://www.protondb.com/";
          }
          "separator"
          {
            name = "Bili";
            url = "https://www.bilibili.com/";
            keyword = "b";
          }
          {
            name = "YTB";
            url = "https://www.youtube.com/";
            keyword = "yt";
          }
          {
            name = "X";
            url = "https://x.com/home";
            keyword = "x";
          }
          {
            name = "Pixiv";
            url = "https://www.pixiv.net/";
          }
          "separator"
          {
            name = "词灵";
            url = "https://next.clingword.com/clingai/study";
            keyword = "cl";
          }
          {
            name = "Server";
            url = "http://nixos.<your-tailnet>.ts.net/";
            keyword = "s";
          }
          # { name = "dsh"; url = "http://127.0.0.1:3080/"; keyword = "dsh"; }
        ];
      }
    ];
  };
}
