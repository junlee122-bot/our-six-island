shader_type spatial;
render_mode cull_disabled;
uniform sampler2D skin : source_color, filter_linear_mipmap_anisotropic;
uniform float swing = .1; // how hard the tail beats
uniform float beat = 9.;
uniform float phase = 0.;
void vertex() {
	float w = smoothstep(.35, -.6, VERTEX.z);
	VERTEX.x += sin(phase * beat + VERTEX.z * 5.) * swing * w;
}
void fragment() {
	ALBEDO = texture(skin, UV).rgb;
	if (!FRONT_FACING) NORMAL = -NORMAL;
	ROUGHNESS = .34; SPECULAR = .5; RIM = .25; RIM_TINT = .6;
}
