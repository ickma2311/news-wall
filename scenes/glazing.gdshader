shader_type spatial;
// View-dependent sky and strip lighting on the miniature's laminated windscreen.
void fragment() {
	vec3 v = reflect(-VIEW,NORMAL);
	float horizon = smoothstep(-.45,.75,v.y);
	float strip = smoothstep(.91,.98,cos((v.x+.4*v.z)*11.0));
	float fresnel = pow(1.0-clamp(dot(VIEW,NORMAL),0.,1.),3.);
	ALBEDO = mix(vec3(.006,.016,.04),vec3(.037,.106,.18),horizon);
	EMISSION = vec3(.19,.37,.52)*(strip*.46+fresnel*.63);
	METALLIC = .35;
	ROUGHNESS = .25;
}
