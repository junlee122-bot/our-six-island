shader_type spatial;
render_mode unshaded;
// A cloud seen through a window: painted flat between the glass and the glazing bars, and cut off where the opening ends.
uniform vec3 mid; uniform vec2 half_size; // the middle of the opening, half as wide, half as tall; round at the top
varying vec3 wp; varying float up;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz; up = VERTEX.y; }
void fragment() {
	vec2 q = wp.xy - mid.xy; float top = half_size.y - half_size.x;
	if (abs(q.x) > half_size.x || q.y < -half_size.y || q.y > top && length(vec2(q.x, q.y - top)) > half_size.x) { discard; }
	float puff = smoothstep(.76, 1., COLOR.r); // a little blue in the folds and underneath, sun on top
	ALBEDO = mix(vec3(.6, .74, .87), vec3(1.5), clamp(.3 + .3 * puff + .75 * smoothstep(.1, .75, up), 0., 1.));
}
