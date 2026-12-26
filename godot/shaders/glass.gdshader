shader_type spatial;
render_mode cull_disabled, depth_draw_never, specular_schlick_ggx;
global uniform float g_glow;
void fragment() { ALBEDO = vec3(.8, .93, .9); ALPHA = .16 + .35 * pow(1. - abs(dot(NORMAL, VIEW)), 2.); ROUGHNESS = .08; EMISSION = vec3(1., .72, .4) * g_glow * .12; }
