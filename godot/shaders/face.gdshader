shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley;
uniform sampler2D tex : source_color, filter_linear_mipmap;
void vertex() { VERTEX += NORMAL * .0012; }
void fragment() { vec4 t = texture(tex, UV); ALBEDO = t.rgb; ALPHA = t.a; ROUGHNESS = .45; }
