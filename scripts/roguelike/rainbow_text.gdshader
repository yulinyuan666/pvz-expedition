shader_type canvas_item;

uniform float cycles_per_screen = 7.0;

void fragment() {
	float ink = max(COLOR.r, max(COLOR.g, COLOR.b));
	float hue = SCREEN_UV.x * cycles_per_screen - TIME * 0.16;
	vec3 rainbow = clamp(abs(fract(hue + vec3(0.0, 0.6667, 0.3333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	COLOR.rgb = mix(COLOR.rgb, mix(vec3(0.52), vec3(1.0), rainbow), smoothstep(0.45, 0.9, ink));
}
