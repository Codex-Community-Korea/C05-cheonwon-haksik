shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear;
uniform float ink_strength = 1.0;
uniform float progress;

float grain(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	return mix(mix(grain(i),grain(i+vec2(1,0)),f.x),
		mix(grain(i+vec2(0,1)),grain(i+vec2(1,1)),f.x), f.y);
}

float graphite(vec2 uv) {
	return 1.0-dot(texture(scene,uv).rgb, vec3(.299,.587,.114));
}

float glint(vec2 point, vec2 size) {
	float d = length(point/size);
	return 1.-smoothstep(.72,1.,d);
}

vec3 soap(vec2 q, float r, float wave) {
	float film = 1.-smoothstep(.99,1.008,r);
	float rim = exp(-abs(r-.985)*14.);
	float line = 1.-smoothstep(.002,.012,abs(r-.992));
	vec3 base = mix(vec3(1.),vec3(1.,.90,.57),film*(.13+.28*r*r+.06*q.y));
	base = mix(base,vec3(1.,.86,.46),rim*.78+line*.2);
	base = mix(base,vec3( .92,.76,.50),line*.6);
	// Two curved reflections and a pair of travelling pinpoints on the film.
	vec2 uv = vec2(q.x-q.y,q.x+q.y)*.7071;
	float shine = glint(vec2(uv.x+.14*wave,r-.855),vec2(.38,.064))*step(uv.y,0.);
	shine += glint(vec2(uv.x-.18,r-.91),vec2(.47,.025))*step(0.,uv.y);
	shine += glint(q-vec2(-.76,-.28),vec2(.055));
	shine += glint(q-vec2(-.67,-.21),vec2(.024));
	shine += .7*glint(q-vec2(.48,.6),vec2(.07,.045));
	return mix(base,vec3(1.),min(1.,shine));
}

void fragment() {
	vec2 canvas = vec2(1920.,1080.);
	vec2 cell = floor(UV*2.);
	vec2 focus = (cell+.5)*canvas*.5;
	// Bottle, board, wrench, letter. Each keeps its own floating phase.
	float order = cell.y < .5 ? cell.x*3. : 2.-cell.x;
	float age = max(0.,progress-order);
	float appear = smoothstep(0.,.24,age);
	float wave = sin(age*2.1-.9);
	vec2 delta = UV*canvas-focus-vec2(14.*wave,19.*cos(age*2.5));
	vec2 bubble = delta/214.;
	bubble *= vec2(1.+.017*wave,1.-.017*wave);
	float radius = length(bubble);
	vec3 paper = vec3(1.);
	if (appear > 0. && radius < 1.23) {
		paper = soap(bubble,radius,wave);
		float tilt = .105*wave;
		mat2 turn = mat2(vec2(cos(tilt),sin(tilt)),vec2(-sin(tilt),cos(tilt)));
		vec2 p = focus+turn*(delta-vec2(0.,8.*cos(age*2.9)))/.74;
		float fiber = grain(floor(p));
		float wobble = noise(p*.088)-.5;
		vec2 uv = p/canvas + vec2(wobble*2.6,noise(p*.15)*1.9-.95)*SCREEN_PIXEL_SIZE;
		vec2 step_x = vec2(SCREEN_PIXEL_SIZE.x*1.5,0.);
		vec2 step_y = vec2(0.,SCREEN_PIXEL_SIZE.y*1.5);
		float center = graphite(uv);
		float east = graphite(uv+step_x);
		float west = graphite(uv-step_x);
		float north = graphite(uv-step_y);
		float south = graphite(uv+step_y);
		// Recover the silhouette even for the pale paper and the envelope.
		float darkest = max(center,max(max(east,west),max(north,south)));
		float lightest = min(center,min(min(east,west),min(north,south)));
		float outline = smoothstep(.004,.07,darkest)-smoothstep(.004,.07,lightest);
		float edge = max(outline*.33,max(darkest-center,center-lightest));
		float echo = abs(center-graphite(uv+step_x*2.6-step_y*1.8));
		float pressure = center*(.62+.38*noise(p*.033));
		float hatch = smoothstep(.48,.98,sin((p.x+.62*p.y)*1.05+wobble*1.8));
		float cross_hatch = smoothstep(.67,1.,sin((p.y-.53*p.x)*.89+wobble*2.));
		float shade = pressure*(.19+.53*hatch+.36*cross_hatch);
		float ink = min(1.,shade+smoothstep(.025,.36,edge)*.95+echo*.27)*(.65+.35*fiber);
		float wash = smoothstep(.005,.11,center)*(.55+.45*noise(p*.021));
		paper = mix(paper,vec3(1.,.87,.58),wash*.52);
		paper = mix(paper,vec3(.23,.18,.14),ink);
	}
	COLOR = vec4(mix(vec3(1.),paper,ink_strength*appear),1.);
}
