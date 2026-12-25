shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, shadows_disabled;
#include "noise.gdshaderinc"
float h1(float n) { return fract(sin(n) * 43758.5); }
void fragment() { float c = floor(UV.x * 190.), s = fract((1. - UV.y) * 1.4 + g_time * (1.1 + h1(c) * .5) + h1(c + 9.)); ALBEDO = vec3(.88, .95, 1.); ROUGHNESS = .15; ALPHA = smoothstep(0., .3, s) * smoothstep(1., .5, s) * step(.25, h1(c + 3.)) * .55; EMISSION = vec3(.02, .025, .03) + vec3(.1, .055, .02) * g_glow; }
