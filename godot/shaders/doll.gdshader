shader_type spatial;
render_mode diffuse_burley, cull_disabled;
// Painted vinyl: the model's own picture, a little snow on the shoulders, wet in rain.
#include "noise.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform vec3 tint = vec3(1.); uniform float rough = .62; uniform float soft = .12; uniform float slim = 0.; uniform float lift = 0.;
// Hair in another colour: how light and dark the drawing is stays, the colour itself is laid over it; ends may take a second one.
uniform float dyed = 0.; uniform vec3 dye = vec3(.5); uniform vec3 tip = vec3(.5); uniform float ground = .5; uniform float grain = .8;
// What hangs comes after what carries it. How freely each point swings is kept in a picture, one dot a vertex.
uniform sampler2D hang : filter_nearest, repeat_disable; uniform float hangs = 0.; instance uniform vec3 swing = vec3(0.);
// Eyes that close and mouths that open, laid over the painted face: the drawing under them never changes.
// Every face is painted straight from the front, so a place on the picture is a place on the face, in metres.
uniform float soot = 0.; uniform float face = 0.; instance uniform vec4 lids = vec4(0.); instance uniform vec4 lips = vec4(0.);
instance uniform vec2 damp = vec2(-1.); // how wet this one is, and how much snow is on them (damp.gd); below nothing: as it rains and snows
varying vec3 op;
varying vec3 wn; varying vec3 wp;
vec3 near_skin(vec2 at) { return textureLod(tex, vec2((at.x + .36) / .72, (1.54 - at.y) / .72), 4.).rgb; }
// Soot: a thumb on the nose, a swipe on each cheek, one over the brow, two small spots. The skin between stays as clean as it was.
float dab(vec2 q, vec2 at, vec2 r, float turn) { q -= at; q = vec2(q.x * cos(turn) + q.y * sin(turn), q.y * cos(turn) - q.x * sin(turn)) / r; float d = length(q) + (vn(vec3(q * vec2(1.1, 2.6), at.x * 90.)) - .5) * .5; return 1. - smoothstep(.7, 1.1, d); }
float dabs(vec2 q) {
	float k = dab(q, vec2(.004, .993), vec2(.032, .022), .2);
	k = max(k, dab(q, vec2(-.176, .915), vec2(.062, .03), .45)); k = max(k, dab(q, vec2(.19, .93), vec2(.046, .034), -.5));
	k = max(k, dab(q, vec2(.085, 1.105), vec2(.06, .024), -.25)); k = max(k, dab(q, vec2(-.06, .858), vec2(.034, .016), .1));
	k = max(k, max(dab(q, vec2(-.115, .945), vec2(.01), 0.), dab(q, vec2(.13, .888), vec2(.012), 0.)));
	return k * .86;
}
// lids: left shut, right shut, how the shut line bends (1 a smile, -1 asleep), blush. lips: half width, corners up, how far open, how far up.
vec3 feel(vec3 c, vec2 q, vec3 brown) {
	float e = q.x < 0. ? lids.x : lids.y; vec2 p = vec2(abs(q.x) - .154, q.y);
	vec3 skin = mix(near_skin(vec2(q.x * .97, .966)), near_skin(vec2(sign(q.x) * .05, 1.0)), smoothstep(.985, 1.06, q.y));
	if (e > .01) {
		vec2 r = (p - vec2(.002, .049 + 1.)) / vec2(.094, .079); float n = clamp((p.x + .004) / .074, -1.3, 1.3);
		float eye = 1. - smoothstep(.93, 1.04, pow(pow(abs(r.x), 2.6) + pow(abs(r.y), 2.6), 1. / 2.6));
		float bend = lids.z; float shut = 1.018 + .006 * bend + (bend * .5) * (.052 * (1. - n * n) - .026) + p.x * .06;
		float wide = 1.108 - .05 * n * n; float at = mix(wide, shut, e);
		c = mix(c, skin, eye * smoothstep(at - .004, at + .004, q.y)); // the lid coming down
		c = mix(c, skin, eye * smoothstep(.72, .96, e)); // and what is left below it
		float thick = .0112 * sqrt(max(0., 1. - n * n * .9)) * (.8 + .35 * n) * smoothstep(0., .25, e);
		float d = abs(q.y - at) ;
		c = mix(c, brown, (1. - smoothstep(thick - .002, thick + .002, d)) * (1. - smoothstep(.97, 1.03, abs(n))));
		vec2 f = p - vec2(.071, shut + .012); // one lash turned out at the corner; a smiling eye has none
		float lash = abs(f.y - f.x * .55); c = mix(c, brown, step(bend, 0.) * (1. - smoothstep(.0025, .005, lash)) * step(-.004, f.x) * (1. - smoothstep(.012, .022, f.x)) * smoothstep(.75, 1., e));
	}
	if (lips.x > .001) {
		vec2 m = vec2(q.x, q.y - .936); vec2 r = (m + vec2(0., .004)) / vec2(.066, .034);
		c = mix(c, near_skin(vec2(q.x * .8, .905)), 1. - smoothstep(.75, 1., length(r)));
		m.y -= lips.w; float n = m.x / lips.x; float k = 1. - n * n; float top = lips.y * n * n; float bot = top - lips.z * k;
		float inside = smoothstep(-.0015, .0015, top - m.y) * smoothstep(-.0015, .0015, m.y - bot) * step(abs(n), 1.);
		float tongue = 1. - smoothstep(.8, 1., length((m - vec2(0., bot - .002)) / vec2(lips.x * .62, lips.z * .52)));
		c = mix(c, mix(vec3(.24, .03, .035), vec3(.78, .2, .19), tongue), inside * smoothstep(.002, .008, lips.z));
		float edge = min(abs(m.y - top), abs(m.y - bot)); float w = .0038 * sqrt(max(0., 1. - n * n * .8));
		c = mix(c, brown, (1. - smoothstep(w - .0012, w + .0016, edge)) * (1. - smoothstep(.96, 1.04, abs(n))) * .9);
	}
	float blush = lids.w * (1. - smoothstep(.2, 1., length((vec2(abs(q.x) - .165, q.y - .955)) / vec2(.085, .05))));
	return mix(c, c * vec3(1.02, .62, .6), blush * .75);
}
void vertex() { VERTEX -= NORMAL * slim; op = VERTEX;
	if (hangs > .5) { float w = texelFetch(hang, ivec2(VERTEX_ID % 256, VERTEX_ID / 256), 0).r; VERTEX += swing * w; VERTEX.y += dot(swing.xz, swing.xz) * w * w * 1.6; }
 wn = normalize(mat3(MODEL_MATRIX) * NORMAL); wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; }
void fragment() {
	// Godot has already turned NORMAL toward the eye on back faces; turning it again would leave them dark.
	vec3 c = texture(tex, UV).rgb;
	if (dyed > .5) {
		vec3 d = pow(c, vec3(.4545)); float skin = ground < .24 ? smoothstep(.42, .59, d.r) * smoothstep(.07, .16, d.r - d.b) : 0.;
		vec3 h = mix(tip, dye, smoothstep(.3, .62, COLOR.r)) * pow(max(dot(d, vec3(.3, .6, .1)) / ground, .05), grain);
		c = mix(pow(min(h, vec3(1.)), vec3(2.2)), c, skin);
	}
	if (face > .5) { // under a shut lid the skin lies as it does all around it (the tangents hold that; bake.gd, closed)
		float e = UV.x < .5 ? lids.x : lids.y; NORMAL = normalize(mix(NORMAL, TANGENT, e)); }
	if (face > .5) { c = feel(c, vec2(UV.x * .72 - .36, 1.54 - UV.y * .72), vec3(.035, .012, .01)); }
	if (soot > .01 && face > .5) { c = mix(c, vec3(.06, .052, .05), dabs(vec2(UV.x * .72 - .36, 1.54 - UV.y * .72)) * soot); }
	float wet = damp.x < 0. ? g_wet : damp.x, lay = damp.y < 0. ? smoothstep(.4, 1., g_snow) * .5 : damp.y;
	c *= tint; c *= 1. - wet * (.16 + .16 * smoothstep(.3, .7, vn(op * 9.)));
	float s = smoothstep(0., .22, wn.y + (vn(op * 34.) * .55 + vn(op * 78.) * .45 - .5) * .9 - mix(1.3, .62, lay)) * step(.02, lay) * (1. - step(.5, face) * smoothstep(1.2, 1.1, op.y)); // small clumps where it can lie; never over the eyes
	ALBEDO = mix(c, vec3(.88, .92, .96), s * .9); ROUGHNESS = mix(mix(rough, .22, wet * .75), .85, s); SPECULAR = .35; SSS_STRENGTH = soft * (1. - face); // that softness is a blur over the finished picture: on a face it smears the eyes
	// Skin keeps a little of its own light, so noses and fringes never cut hard shadows across a face.
	BACKLIGHT = c * lift; EMISSION = c * lift * (1. - .85 * g_glow);
}
