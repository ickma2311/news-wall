shader_type spatial;
render_mode unshaded;
uniform vec3 stone : source_color;
uniform vec2 half_size;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	// Rounded glass-ceramic edges and grazing light from the planet aperture.
	vec2 rim = half_size - abs(local.xy);
	float distance_edge = min(rim.x,rim.y);
	float bevel = 1.-smoothstep(.2,4.,distance_edge);
	float falloff = 1.-smoothstep(0.,31.,distance_edge);
	vec2 p = local.xy/half_size;
	float side = smoothstep(-.4,.7,NORMAL.z);
	float sheen = pow(max(dot(normalize(VIEW),normalize(vec3(.25,.55,1))),0.),14.);
	vec3 tint = mix(vec3(.74,.76,1.),vec3(1.05,.97,1.),.5+.5*p.y);
	vec3 tile = stone*tint*(.64+.55*sheen+.24*p.y-.22*falloff);
	tile += vec3(.011,.022,.037)*bevel*(.5+.5*p.y);
	ALBEDO = tile*(.42+.58*side);
}
