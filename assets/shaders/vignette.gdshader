shader_type canvas_item;

uniform float intensity : hint_range(0.0, 1.0) = 0.0;
uniform vec3 tint : source_color = vec3(0.3, 0.02, 0.02);

void fragment() {
	vec2 p = UV - vec2(0.5);
	float d = length(p * vec2(1.3, 1.0)) * 1.5;
	float v = smoothstep(0.38, 1.02, d);
	COLOR = vec4(tint, v * intensity);
}
