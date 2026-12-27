shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec2 p = UV * vec2(1066.0, 600.0);
	float plank = floor(p.y / 57.0);
	float y = mod(p.y, 57.0);
	float grain = sin(y * 1.3 + 1.4 * sin(p.x * .018 + plank) + .7 * sin(p.x * .043));
	float tone = .46 + .12 * grain + .13 * sin(y * .22 + sin(p.x * .011)) + .08 * sin(plank * 3.8);
	vec3 wood = mix(vec3(.36,.21,.12), vec3(.69,.46,.28), tone);
	wood *= .76 + .24 * smoothstep(.5, 2.0, min(y, 57.0-y));
	COLOR = vec4(wood, 1.0);
}
