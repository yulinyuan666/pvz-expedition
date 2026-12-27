
shader_type canvas_item;
render_mode unshaded;

float grain(vec2 point) {
	return fract(sin(dot(point, vec2(17.71, 91.27))) * 43758.5453);
}

float wash(vec2 point) {
	vec2 cell = floor(point);
	vec2 blend = smoothstep(vec2(0.0), vec2(1.0), fract(point));
	return mix(
		mix(grain(cell), grain(cell + vec2(1.0, 0.0)), blend.x),
		mix(grain(cell + vec2(0.0, 1.0)), grain(cell + vec2(1.0)), blend.x),
		blend.y
	);
}

void fragment() {
	vec2 st = UV;
	vec2 edge_distance = min(st, vec2(1.0) - st);
	float edge = 1.0 - smoothstep(0.0, 0.19, min(edge_distance.x, edge_distance.y));
	float stain = wash(st * vec2(7.0, 5.0)) * 0.11 + wash(st * 30.0) * 0.045;
	float fleck = (grain(FRAGCOORD.xy) - 0.5) * 0.048;
	vec3 parchment = mix(vec3(0.956, 0.895, 0.746), vec3(0.63, 0.45, 0.29), edge * 0.2 + stain);
	COLOR = vec4(parchment + fleck, 1.0);
}
