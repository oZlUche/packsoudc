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

// xy carries the location of each contraction weighted by its envelope.
vec3 pulse(float t, float peak, float strength, vec2 spot) {
	float x = (t-peak) / (t < peak ? 0.095 : 0.185);
	return vec3(spot,1.0)*strength*exp(-x*x);
}

void fragment() {
	vec2 p = UV - 0.5;
	vec4 c = texture(TEXTURE,UV);
	if(kind == 0) {
		// The static sprite contains the heart. Keep its silhouette visible at rest.
		float t = mod(seconds,12.0);
		vec3 b = pulse(t,0.68,0.92,vec2(-0.057,-0.047))
			+ pulse(t,1.08,0.54,vec2(0.048,0.005))
			+ pulse(t,2.52,0.81,vec2(0.054,-0.050))
			+ pulse(t,3.83,0.66,vec2(-0.023,0.039))
			+ pulse(t,4.37,0.44,vec2(-0.048,-0.024))
			+ pulse(t,6.11,1.00,vec2(0.028,-0.034))
			+ pulse(t,6.48,0.59,vec2(-0.052,-0.015))
			+ pulse(t,7.88,0.73,vec2(0.012,0.047))
			+ pulse(t,9.42,0.88,vec2(-0.040,-0.058))
			+ pulse(t,9.91,0.48,vec2(0.039,-0.009))
			+ pulse(t,11.23,0.76,vec2(-0.018,0.018));
		vec2 local = UV-vec2(0.5,0.447);
		float core = 1.0-smoothstep(0.137,0.211,length(local));
		vec2 spot = b.xy/max(b.z,0.0001);
		vec2 offset = (local*0.108 + spot*0.14)*b.z*core;
		c = textureGrad(TEXTURE,UV-offset,dFdx(UV),dFdy(UV));
		float blush = 1.0-smoothstep(0.015,0.151,length(local-spot));
		c.rgb += vec3(0.34,0.058,0.043)*core*b.z*(0.24+blush);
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
	} else if(kind == 3) {
		// Turn the spoke disc about its axle in pixel space, preserving the rim and hub.
		float t = mod(seconds,6.0);
		float angle = TAU*0.5*(smoothstep(0.72,2.30,t)+smoothstep(3.90,4.98,t));
		vec2 axle = vec2(110.5,207.5);
		vec2 q = UV*vec2(480.0,320.0)-axle;
		float r = length(q);
		vec2 coord = (turn(q,-angle)+axle)/vec2(480.0,320.0);
		vec4 spokes = textureGrad(TEXTURE,coord,dFdx(UV),dFdy(UV));
		c = mix(c,spokes,smoothstep(20.0,24.0,r)*(1.0-smoothstep(67.0,71.0,r)));
	} else if(kind == 4) {
		// Reveal two narrow gold eyes through the resting lids, then let them close.
		float t = mod(seconds,6.0);
		float awake = smoothstep(0.86,2.02,t)*(1.0-smoothstep(3.0,4.14,t));
		vec2 eye = UV*480.0-vec2(240.5,126.5);
		eye.x = abs(eye.x)-9.0;
		float lid = abs(eye.y+0.023*eye.x*eye.x);
		float slit = 1.0-smoothstep(0.74,1.12,length(vec2(eye.x/6.1,lid/(0.6+3.4*awake))));
		float glow = 1.0-smoothstep(1.0,11.0,length(eye));
		c.rgb += vec3(0.58,0.31,0.048)*glow*awake;
		c.rgb = mix(c.rgb,vec3(1.0,0.94,0.54),slit*awake);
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
