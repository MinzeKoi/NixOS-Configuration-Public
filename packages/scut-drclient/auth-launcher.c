#define _GNU_SOURCE
#include <grp.h>
#include <pwd.h>
#include <stdio.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <unistd.h>

/* 仅运行固定后端和只读资源，避免 root 执行用户目录中的 hostinfo.sh。 */
int main(void) {
	struct passwd *user = getpwnam(SCUT_ALLOWED_USER);
	if (user == NULL || (getuid() != user->pw_uid && getuid() != 0)) {
		fprintf(stderr, "DrClient: only %s may start authentication.\n", SCUT_ALLOWED_USER);
		return 1;
	}
	if (geteuid() != 0) {
		fputs("DrClient: deploy the NixOS security wrapper first.\n", stderr);
		return 1;
	}
	umask(0077);
	/* 保留调用者的真实 UID，使图形界面仍可终止自己的认证子进程。 */
	if (clearenv() != 0 || setgroups(0, NULL) != 0 || chdir("@clientDir@") != 0) {
		perror("DrClient authentication setup");
		return 1;
	}
	/* 原客户端参数包含可写配置目录；改为固定的学校认证资源目录。 */
	char *args[] = { "@clientDir@/drcomauthsvr", "-f", "@clientDir@/", "-l", "1", NULL };
	char *env[] = { "PATH=@runtimePath@", "LANG=C", "HOME=/root", NULL };
	execve(args[0], args, env);
	perror("DrClient authentication backend");
	return 1;
}
