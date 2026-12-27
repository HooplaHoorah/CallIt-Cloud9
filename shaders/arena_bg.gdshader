shader_type canvas_item;
// Animated esports-arena backdrop: deep navy gradient, sweeping light stripes, soft vignette.
uniform vec4 col_top : source_color = vec4(0.02, 0.06, 0.16, 1.0);
uniform vec4 col_bottom : source_color = vec4(0.04, 0.16, 0.32, 1.0);
uniform vec4 stripe_col : source_color = vec4(0.31, 0.76, 0.97, 1.0);
uniform float pulse = 0.0;

void fragment() {
	vec2 uv = UV;
	vec3 c = mix(col_top.rgb, col_bottom.rgb, uv.y);
	float s = sin((uv.x * 6.0 + uv.y * 3.0) - TIME * 0.6);
	float stripes = smoothstep(0.92, 1.0, s) * 0.10;
	float grid = (step(0.985, fract(uv.x * 24.0)) + step(0.985, fract(uv.y * 14.0))) * 0.03;
	c += stripe_col.rgb * (stripes + grid);
	float d = distance(uv, vec2(0.5));
	c *= 1.0 - smoothstep(0.35, 0.85, d) * 0.6;
	c += stripe_col.rgb * pulse * 0.25 * (1.0 - d);
	COLOR = vec4(c, 1.0);
}
