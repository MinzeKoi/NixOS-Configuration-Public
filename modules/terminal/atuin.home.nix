{
  # ====== Fish 本地历史搜索 ======
  programs.atuin = {
    enable = true;
    # Bash 保留原有的 fzf 历史搜索。
    enableBashIntegration = false;
    enableFishIntegration = true;
    flags = [ "--disable-up-arrow" ];
    forceOverwriteSettings = true;
    settings = {
      auto_sync = false;
      update_check = false;
      style = "compact";
      inline_height = 20;
      search_mode = "fuzzy";
      filter_mode = "global";
      enter_accept = true;
    };
  };

  # Ctrl+R 交给 Atuin，fzf 继续负责选文件与切换目录。
  programs.fzf.historyWidget.fish.command = "";
}
