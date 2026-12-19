/* A built core, loaded as Diatom loads one, without a game: for the cores
 * mk/build-armhf-cores.sh builds for a 32-bit card, which no device of the
 * builder's runs. That script runs it on each core before installing it, in
 * a linux/arm/v7 container (through binfmt/QEMU on another host), so a core
 * that cannot load on the A33's armhf is never put on a card.
 *
 *   core-load-check CORE.so
 *
 * Holds that the core dlopens (every library and symbol it needs is
 * there), speaks this libretro API (retro_api_version), names itself
 * (retro_get_system_info) and starts and ends (retro_init, retro_deinit),
 * in the order a frontend calls them, retro_set_environment first. Prints "name version" on success, exit 0. */
#define _GNU_SOURCE
#include <dlfcn.h>
#include <stdarg.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>

#include "libretro.h"

static void core_log(enum retro_log_level level, const char *fmt, ...)
{
	va_list ap;
	(void)level;
	va_start(ap, fmt);
	vfprintf(stderr, fmt, ap);
	va_end(ap);
}

/* What a frontend answers before a game: the folders and a log. Everything
 * else is refused, which every core must cope with (a frontend need not
 * know a call). */
static bool env(unsigned cmd, void *data)
{
	switch (cmd) {
	case RETRO_ENVIRONMENT_GET_SYSTEM_DIRECTORY:
	case RETRO_ENVIRONMENT_GET_SAVE_DIRECTORY:
		*(const char **)data = "/tmp";
		return true;
	case RETRO_ENVIRONMENT_GET_LOG_INTERFACE:
		((struct retro_log_callback *)data)->log = core_log;
		return true;
	default:
		return false;
	}
}

#define SYM(name) \
	name##_t name = (name##_t)dlsym(h, #name); \
	if (!name) { fprintf(stderr, "core-load-check: %s: no %s\n", argv[1], #name); return 1; }

typedef unsigned (*retro_api_version_t)(void);
typedef void (*retro_set_environment_t)(retro_environment_t);
typedef void (*retro_init_t)(void);
typedef void (*retro_deinit_t)(void);
typedef void (*retro_get_system_info_t)(struct retro_system_info *);

int main(int argc, char **argv)
{
	if (argc != 2) {
		fprintf(stderr, "usage: core-load-check CORE.so\n");
		return 2;
	}
	void *h = dlopen(argv[1], RTLD_NOW | RTLD_LOCAL);
	if (!h) {
		fprintf(stderr, "core-load-check: %s\n", dlerror());
		return 1;
	}
	SYM(retro_api_version)
	SYM(retro_set_environment)
	SYM(retro_init)
	SYM(retro_deinit)
	SYM(retro_get_system_info)
	if (retro_api_version() != RETRO_API_VERSION) {
		fprintf(stderr, "core-load-check: %s: libretro API %u, not %u\n",
		        argv[1], retro_api_version(), RETRO_API_VERSION);
		return 1;
	}
	retro_set_environment(env);
	struct retro_system_info si;
	memset(&si, 0, sizeof(si));
	retro_get_system_info(&si);
	if (!si.library_name || !*si.library_name) {
		fprintf(stderr, "core-load-check: %s: no name\n", argv[1]);
		return 1;
	}
	retro_init();
	retro_deinit();
	printf("%s %s\n", si.library_name, si.library_version ? si.library_version : "");
	return 0;
}
