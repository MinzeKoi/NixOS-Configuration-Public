{ pkgs, ... }:
{

programs.opencode.enable = true;

# 让opencode以中文思考及输出
# 项目地址https://github.com/skxingyu/opencode-zh-thinking
xdg.configFile = {
	"opencode/AGENTS.md" = {
		force = true;
		source = ./opencode-zh-thinking-main/AGENTS.md;
	};
	"opencode/opencode.json" = {
		force = true;
		source = ./opencode-zh-thinking-main/opencode.json;
	};
	"opencode/instructions/workflow.md" = {
		force = true;
		source = 
		./opencode-zh-thinking-main/instructions/workflow.md;
	};
	"opencode/prompts/compose-zh.md" = {
		force = true;
		source = 
		./opencode-zh-thinking-main/prompts/compose-zh.md;
	};
	"opencode/prompts/build-zh.txt" = {
		force = true;
		source = 
		./opencode-zh-thinking-main/prompts/build-zh.txt;
	};
	
};

}
