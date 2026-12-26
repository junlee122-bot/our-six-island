shader_type spatial;
render_mode cull_disabled, depth_draw_always;
#include "noise.gdshaderinc"
void fragment() { float x = UV.x * 9., f = UV.y * 3.2 - g_time * 1.5; float s = vn(vec3(x * 1.6, f * .8, 0.)) * .55 + vn(vec3(x * 5., f * 1.6, 3.)) * .45; float w = smoothstep(.35, .72, s + UV.y * .22); ALBEDO = mix(vec3(.24, .5, .56), vec3(.93, .97, 1.), w); ROUGHNESS = .2; SPECULAR = .5; float e = min(UV.x, 1. - UV.x); ALPHA = smoothstep(0., .12, e + (s - .5) * .1) * .96; }
