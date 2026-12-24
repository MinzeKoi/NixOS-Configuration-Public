{ ... }:
{

  # ====== Git 工作流与全局忽略规则 ======
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Your Name";
        email = "you@example.com";
      };
      core.quotepath = false;
      diff.algorithm = "histogram";
      merge.conflictStyle = "zdiff3";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      rerere.enabled = true;
      branch.sort = "-committerdate";
    };
    ignores = [
      "result"
      "result-*"
      ".direnv/"
      "*.aux"
      "*.log"
      "*.fls"
      "*.fdb_latexmk"
      "*.synctex.gz"
      ".DS_Store"
      "*.swp"
    ];
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true;
  };

  # ====== GitHub 登录：浏览器授权一次，Git 通过凭据助手推送 ======
  programs.gh = {
    enable = true;
    settings.git_protocol = "https";
    gitCredentialHelper.enable = true;
  };

}
