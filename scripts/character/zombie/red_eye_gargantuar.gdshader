shader_type canvas_item;

void fragment() {
	vec4 paint = COLOR;
	vec3 source = texture(TEXTURE, UV).rgb;
	float left = length((UV - vec2(0.195, 0.617)) / vec2(0.097, 0.075));
	float right = length((UV - vec2(0.679, 0.567)) / vec2(0.190, 0.138));
	float eye = (1.0 - smoothstep(0.84, 1.14, min(left, right))) * smoothstep(0.49, 0.70, source.g);
	paint.rgb = mix(paint.rgb, paint.rgb * vec3(1.0, 0.19, 0.17), eye);
	COLOR = paint;
}
