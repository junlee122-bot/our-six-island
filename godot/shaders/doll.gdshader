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
varying vec3 wn; varying vec3 wp;
void vertex() { VERTEX -= NORMAL * slim;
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
	c *= tint; c *= 1. - g_wet * .14;
	float s = .55 * smoothstep(.55, .95, wn.y + (vn(wp * 14.) - .5) * .5) * smoothstep(.4, 1., g_snow);
	ALBEDO = mix(c, vec3(.88, .92, .96), s * .5); ROUGHNESS = mix(rough, .3, g_wet * .5); SPECULAR = .35; SSS_STRENGTH = soft;
	// Skin keeps a little of its own light, so noses and fringes never cut hard shadows across a face.
	BACKLIGHT = c * lift; EMISSION = c * lift * (1. - .85 * g_glow);
}
