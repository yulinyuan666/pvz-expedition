shader_type canvas_item;

void fragment() {
	vec4 paint = COLOR;
	vec3 source = texture(TEXTURE, UV).rgb;
	float red = smoothstep(0.09, 0.26, source.r - max(source.g, source.b));
	float luminance = dot(paint.rgb, vec3(0.299, 0.587, 0.114));
	vec3 charcoal = luminance * vec3(0.52, 0.58, 0.69);
	COLOR = vec4(mix(paint.rgb, charcoal, red), paint.a);
}
