shader_type canvas_item;
uniform float seconds;
uniform int kind;

vec2 turn(vec2 p, float angle) {
	float c = cos(angle);
	float s = sin(angle);
	return vec2(c*p.x-s*p.y, s*p.x+c*p.y);
}

float sigil(vec2 p, float index) {
	// Engraved arc, fork and diamond strokes. Coordinates in local seal space.
	float stem = max(abs(p.x),abs(p.y)-0.58);
	float fork = max(abs(abs(p.x)*0.95+p.y+0.12),abs(p.x)-0.47);
	float ring = abs(length(p)-0.47);
	float diamond = abs(abs(p.x)+abs(p.y)*0.77-0.49);
	float d = index < 0.5 ? min(stem,fork) : min(stem,ring);
	if(index > 1.5) { d = diamond; }
	return 1.0-smoothstep(0.075,0.16,d);
}

void fragment() {
	vec2 p = UV - 0.5;
	vec4 c = texture(TEXTURE,UV);
	if(kind == 0) {
		// Two contractions per cycle. The reflected red light stays inside the gem.
		float t = fract(seconds / 3.0);
		float beat = exp(-pow(abs(t-0.23)*15.0,2.0)) + 0.72*exp(-pow(abs(t-0.39)*19.0,2.0));
		vec2 q = p - vec2(0.0,0.038 + 0.009*sin(t*TAU));
		q /= vec2(0.143,0.166)*(1.0+0.38*beat);
		q.y = -q.y;
		float d = length(vec2(q.x,q.y - 0.65*sqrt(abs(q.x)) + 0.22)) - 0.88;
		float body = 1.0-smoothstep(-0.06,0.06,d);
		float rim = 1.0-smoothstep(0.015,0.14,abs(d));
		float glint = 1.0-smoothstep(0.06,0.25,length(q-vec2(-0.42,0.63)));
		vec3 inner = vec3(0.41,0.01,0.045)+vec3(0.45,0.062,0.05)*(beat+q.y*0.46);
		c.rgb = mix(c.rgb,inner,body);
		c.rgb += vec3(0.56,0.21,0.115)*(rim*(0.68+0.65*beat)+glint*0.75);
		c.rgb += vec3(0.34,0.07,0.04)*beat*(1.0-smoothstep(0.15,0.265,length(p)));
	} else if(kind == 1) {
		float t = fract(seconds/6.0);
		float awake = smoothstep(0.06,0.24,t)*(1.0-smoothstep(0.63,0.85,t));
		float pulse = 0.5+0.5*cos(t*TAU*2.0);
		vec2 core = UV-vec2(0.5,0.777);
		c.rgb += vec3(0.40,0.14,0.025)*awake*(1.0-smoothstep(0.0,0.075,length(core)));
		// Carved inscription confined to the front of the plinth.
		vec2 line = vec2(abs(core.x),core.y);
		float plate = (1.0-smoothstep(0.193,0.20,line.x))*smoothstep(0.065,0.073,line.x)
			*(1.0-smoothstep(0.062,0.073,abs(line.y)));
		float column = floor((line.x-0.068)/0.044);
		float stroke = sigil(vec2((line.x-0.09-column*0.044)/0.031,line.y/0.067),column);
		float reveal = smoothstep(0.0,0.24,t-line.x*0.74)*(1.0-smoothstep(0.64,0.82,t));
		c.rgb = mix(c.rgb,vec3(0.43,0.15,0.045),plate*reveal*0.87);
		c.rgb = mix(c.rgb,vec3(1.0,0.79+0.1*pulse,0.38),stroke*plate*reveal);
	} else {
		// Two concentric rigid pieces, keeping the outer frame and contact shadow fixed.
		vec2 center = vec2(0.505,0.511);
		vec2 q = UV-center;
		float r = length(q);
		vec2 coord = turn(q,-seconds*TAU/24.0)+center;
		// The hand-painted central star sits slightly below the dial axle.
		// Spin it inside the brass ring in dial space so the sun stays intact.
		vec2 hub = vec2(0.506,0.532);
		vec2 inner = coord-hub;
		if (length(inner)<0.154) {
			coord = turn(inner,seconds*TAU/8.0)+hub;
		}
		vec4 dial = textureGrad(TEXTURE,coord,dFdx(UV),dFdy(UV));
		c = mix(dial,c,smoothstep(0.406,0.413,r));
	}
	COLOR = c;
}
