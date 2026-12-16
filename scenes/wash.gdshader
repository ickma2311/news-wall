shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 accent : source_color;
uniform float brightness = 1.;
void fragment() {
	vec2 a = (UV-.5)*2.;
	float height = 1.-UV.y;
	float x = length(a.x);
	float pool = pow(max(0.,1.-x*x),2.)*pow(max(0.,1.-height),2.);
	float stripe = pow(max(0.,1.-x*x),.9)*exp(-25.*height);
	ALBEDO = accent;
	ALPHA = brightness*(.23*pool+.40*stripe);
}
