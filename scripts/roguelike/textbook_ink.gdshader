shader_type canvas_item;

// Fade the painted page edges into the route paper and keep the ink drawing intact.
void fragment() {
	vec4 paint = texture(TEXTURE, UV);
	vec2 edge = min(UV, vec2(1.0) - UV);
	float feather = smoothstep(0.0, 0.065, min(edge.x, edge.y));
	vec3 ink = min(paint.rgb / vec3(1.0, 0.91, 0.72), vec3(1.0));
	COLOR = vec4(ink * vec3(0.965, 0.906, 0.788), paint.a * feather);
}
