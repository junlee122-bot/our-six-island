shader_type canvas_item;
// The same print on a card in the book.
#include "print.gdshaderinc"
uniform vec3 cover : source_color = vec3(1.);
uniform vec3 second : source_color = vec3(1.);
uniform int kind = 0;
uniform vec2 metres = vec2(1.);
void fragment() { COLOR = vec4(print_on(kind, cover, second, UV * metres + 3., metres.x * fwidth(UV.x)), 1.); }
