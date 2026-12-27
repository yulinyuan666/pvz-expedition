shader_type canvas_item;

void fragment() {
	float heat = max(COLOR.r, max(COLOR.g, COLOR.b));
	float core = smoothstep(0.14, 0.88, COLOR.g * 0.72 + COLOR.b * 0.28);
	float shimmer = 0.93 + 0.07 * sin(TIME * 7.0 + UV.y * 19.0 - UV.x * 5.0);
	vec3 electric = mix(vec3(0.38, 0.19, 1.0), vec3(0.02, 0.87, 1.0), smoothstep(0.0, 0.72, core));
	vec3 flame = mix(electric, vec3(0.83, 1.0, 1.0), smoothstep(0.55, 1.0, core));
	COLOR.rgb = flame * max(0.46, heat) * shimmer;
}
