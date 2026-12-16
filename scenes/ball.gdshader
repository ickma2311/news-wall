shader_type spatial;
varying vec3 surface;
void vertex() { surface = VERTEX; }
void fragment() {
	// The five closest neighbors of each icosahedron vertex bound a pentagon.
	vec3 p = abs(normalize(surface));
	vec3 a = vec3(.525731,.850651,0.);
	vec3 d = vec3(dot(p,a),dot(p,a.zxy),dot(p,a.yzx));
	float tip = max(d.x,max(d.y,d.z));
	float runner = max(min(d.x,d.y),min(max(d.x,d.y),d.z));
	float edge = max(runner,max(dot(p,vec3(-a.x,a.y,0.)),
		max(dot(p,vec3(0.,-a.x,a.y)),dot(p,vec3(a.y,0.,-a.x)))));
	float line = tip-edge;
	float dark = smoothstep(.207,.218,line);
	float seam = smoothstep(0.,.016,min(line,abs(line-.21)));
	ALBEDO = mix(vec3(.84,.86,.87),vec3(.009,.012,.021),dark)*(.57+.43*seam);
	ROUGHNESS = .47;
}
