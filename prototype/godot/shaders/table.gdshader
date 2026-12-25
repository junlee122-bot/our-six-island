shader_type spatial;
render_mode unshaded, depth_draw_never, blend_mix, fog_disabled;
varying vec2 p;
void vertex() { p = VERTEX.xz; }
void fragment() { vec2 q = abs(p - vec2(1.6)) - vec2(17., 13.); ALBEDO = vec3(.04, .04, .07); ALPHA = .5 * exp(-length(max(q, 0.)) * .33); }
