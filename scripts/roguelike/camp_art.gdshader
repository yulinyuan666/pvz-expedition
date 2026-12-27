
shader_type canvas_item;

void fragment() {
	vec4 paint = COLOR;
	float luminance = dot(paint.rgb, vec3(0.299, 0.587, 0.114));
	vec3 paper_ink = mix(vec3(0.22, 0.15, 0.10), vec3(0.96, 0.85, 0.65), luminance);
	COLOR = vec4(mix(paint.rgb, paper_ink, 0.56), paint.a);
}
