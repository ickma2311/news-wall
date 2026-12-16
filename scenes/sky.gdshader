shader_type spatial;
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;
varying vec3 point;
void vertex() { point = VERTEX; }
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031,.1030,.0973));
	q += dot(q, q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float haze(vec2 p) {
	vec2 x = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(x),hash(x+vec2(1,0)),f.x),mix(hash(x+vec2(0,1)),hash(x+1.),f.x),f.y);
}
float stars(vec2 p, float size) {
	vec2 seed = floor(p);
	float r = hash(seed);
	vec2 d = fract(p)-(.25+vec2(hash(seed+.764),hash(seed+48.))*.5);
	float light = 1.-smoothstep(0.,size,length(d));
	return smoothstep(.74,.99,r)*light;
}
void fragment() {
	vec3 d = normalize(point);
	vec2 p = vec2(atan(d.x,-d.z),asin(d.y));
	float n = haze(p*4.1+5.)*.5+haze(p*11.6)*.27+haze(p*23.7)*.14+haze(p*45.)*.09;
	float band = exp(-7.*abs(p.y-.2*sin(3.*p.x)+.09-n*.19));
	vec3 dust = mix(vec3(.045,.028,.13),vec3(.006,.099,.216),smoothstep(-.8,.4,p.x));
	float glow = pow(max(0.,dot(d,normalize(vec3(0.,.132,-1.)))),10.);
	vec3 sky = vec3(.001,.002,.008)+glow*vec3(.0,.025,.069)+dust*band*n*n;
	float points = stars(p*21.,.025)*.75+stars(p*53.,.046)*.4+stars(p*100.,.072)*.14;
	ALBEDO = sky+points*vec3(.55,.75,1.);
}
