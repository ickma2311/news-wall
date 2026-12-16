shader_type spatial;
render_mode unshaded;
uniform sampler2D land : filter_linear_mipmap, repeat_enable;
varying vec3 geo;
void vertex() { geo = VERTEX; }
float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx)*vec3(.1031,.103,.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float grain(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(cell),hash(cell+vec2(1.,0.)),f.x),mix(hash(cell+vec2(0.,1.)),hash(cell+1.),f.x),f.y);
}
void fragment() {
	vec3 d = normalize(geo);
	vec2 uv = vec2(.5 + atan(d.x,d.z)/TAU,.5 - asin(d.y)/PI);
	float terrain = texture(land,uv).r;
	float rim = 1.0 - clamp(dot(NORMAL,VIEW),0.,1.);
	float sun = smoothstep(-.2,1.,dot(NORMAL,normalize(vec3(-.69,1.,.12))));
	vec2 cells = uv*vec2(720.,360.);
	vec2 lines = abs(fract(cells/30.+.5)-.5);
	float grid = 1.-smoothstep(.0,.011,min(lines.x,lines.y));
	float coast = abs(terrain-textureLod(land,uv,3.2).r);
	float m = grain(cells*.09)*.5+grain(cells*.31)*.3+grain(cells*.78)*.2;
	vec2 dots = cells*1.8;
	float urban = hash(floor(dots))*.56+grain(cells*.18)*.25+grain(cells*.044)*.19;
	float intensity = smoothstep(.708,.987,urban+.094*coast);
	float lights = intensity*(1.-smoothstep(.03,.48,length(fract(dots)-.5)))*terrain*(1.-rim);
	vec3 sea = mix(vec3(.002,.008,.043),vec3(.027,.11,.30),sun);
	vec3 soil = mix(vec3(.009,.026,.078),vec3(.041,.22,.34),sun)*(.51+m);
	vec3 base = mix(sea,soil,terrain);
	base += vec3(.02,.13,.22)*coast+vec3(.006,.023,.038)*grid;
	base += lights*vec3(2.1,1.19,.42);
	base += vec3(.20,.42,.68)*smoothstep(.61,.86,m)*sun*.58;
	ALBEDO = base+vec3(.014,.16,.66)*pow(rim,2.7)+vec3(.29,.82,1.)*pow(rim,8.);
}
