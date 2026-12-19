/* OpenGL ES 2.0 for Diatom's GPU drawing, on a GPU that has nothing newer
 * (the GA36-MB's Mali-400 on Mesa's Lima). The ports draw with OpenGL ES 3.0
 * and the shaders are GLSL ES 3.00 (port/gles_shaders.h, which ZyperOS's
 * PICO-8 shim compiles as they are); on a context of 2.0 gl_start sets
 * g_gles2 (port/gles_state.h), and compile() (port/gles_draw.h) hands the
 * driver each shader through gles2_source(): the same source behind a
 * prelude of compatibility macros, the way libretro's GLSL shaders run one
 * source on GLSL 1.00 and 3.00 (their COMPAT_VARYING, COMPAT_TEXTURE and
 * FragColor). A port on OpenGL ES 3.0 never comes here, so what it draws is
 * what it drew before.
 *
 * What GLSL ES 3.00 has and 1.00 does not, and what stands in for it:
 * - `in` and `out`: `attribute` and `varying` in the vertex shader,
 *   `varying` in the fragment shader;
 * - the fragment's own `out vec4 o_color`: gl_FragColor, its declaration
 *   taken out;
 * - texture(): texture2D(), through gles2_tex, which also does what the
 *   texture's swizzle (GL_TEXTURE_SWIZZLE_*, OpenGL ES 3.0's alone) does on
 *   3.0: u_swz.x 1 swaps red and blue, for the BGRA bytes uploaded as RGBA,
 *   and u_swz.y 1 reads alpha as 1. Every place that binds a texture to draw
 *   sets it (gles2_swz, port/gles_draw.h); a program with no such uniform
 *   ignores it;
 * - `precision highp float` in a fragment shader: optional in 1.00, so
 *   highp where GL_FRAGMENT_PRECISION_HIGH says the GPU has it and mediump
 *   where not, as libretro's shaders choose.
 *
 * Plain C, no GL, so tools can run the same text through a driver to check
 * it. Not a header of declarations: static definitions, for each file that
 * includes it. */
#ifndef DIATOM_GLES_COMPAT_H
#define DIATOM_GLES_COMPAT_H

#include <stdbool.h>
#include <stdlib.h>
#include <string.h>

static const char GLES2_VERTEX_PRELUDE[] =
	"#version 100\n"
	"#define in attribute\n"
	"#define out varying\n";

static const char GLES2_FRAGMENT_PRELUDE[] =
	"#version 100\n"
	"#ifdef GL_FRAGMENT_PRECISION_HIGH\n"
	"precision highp float;\n"
	"#else\n"
	"precision mediump float;\n"
	"#endif\n"
	"uniform vec2 u_swz;\n"
	"vec4 gles2_tex(sampler2D s, vec2 c) {\n"
	"	vec4 t = texture2D(s, c);\n"
	"	t = mix(t, t.bgra, u_swz.x);\n"
	"	t.a = mix(t.a, 1.0, u_swz.y);\n"
	"	return t;\n"
	"}\n"
	"#define in varying\n"
	"#define texture gles2_tex\n"
	"#define o_color gl_FragColor\n";

/* The lines of a GLSL ES 3.00 source that 1.00 has no place for: the
 * version (the prelude's is first), the fragment's precision (the
 * prelude's chooses) and its output's declaration (gl_FragColor is
 * built in) */
static const char *const GLES2_DROPPED[] = {
	"#version 300 es\n",
	"precision highp float;\n",
	"precision mediump float;\n",
	"out vec4 o_color;\n",
};

/* SRC, a GLSL ES 3.00 shader of Diatom's, as GLSL ES 1.00: a string the
 * caller frees, or NULL when out of memory */
static char *gles2_source(const char *src, bool fragment)
{
	const char *pre = fragment ? GLES2_FRAGMENT_PRELUDE : GLES2_VERTEX_PRELUDE;
	size_t pre_len = strlen(pre), n = strlen(src);
	char *out = malloc(pre_len + n + 1), *o;
	const char *p = src;

	if (!out) return NULL;
	memcpy(out, pre, pre_len);
	o = out + pre_len;
	while (*p) {
		const char *eol = strchr(p, '\n');
		size_t len = eol ? (size_t)(eol - p) + 1 : strlen(p);
		bool drop = false;
		size_t i;

		for (i = 0; i < sizeof GLES2_DROPPED / sizeof GLES2_DROPPED[0]; i++)
			if (len == strlen(GLES2_DROPPED[i]) && !memcmp(p, GLES2_DROPPED[i], len))
				drop = true;
		if (!drop) {
			memcpy(o, p, len);
			o += len;
		}
		p += len;
	}
	*o = '\0';
	return out;
}

#endif
