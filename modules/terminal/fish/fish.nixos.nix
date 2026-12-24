{ ... }:
{
  programs.fish = {
    enable = true;
    # 关闭每次切换按 manpage 批量生成系统级 fish 补全（fish 内置补全不受影响）
    generateCompletions = false;
  };
}
