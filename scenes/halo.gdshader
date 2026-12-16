shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled;
uniform vec3 tint : source_color = vec3(.12,.66,1.);
uniform float edge = 0.0;
void fragment() {
	float r = length(UV-.5)*2.;
	float dist = max(0., r-edge);
	float amount = exp(-dist*9.)*.52+exp(-dist*4.)*.15;
	ALBEDO = tint;
	ALPHA = amount*smoothstep(0.,.12,1.-r);
}
