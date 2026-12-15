shader_type canvas_item;
uniform float seconds;
uniform int kind;
uniform vec2 pulse_origin;
uniform float strength;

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

// Signed distance in master pixels. Vertices wind clockwise in image coordinates.
float edge(vec2 a, vec2 b, vec2 p) {
	vec2 d = normalize(b-a);
	return dot(vec2(-d.y,d.x),p-a);
}

float glint(vec2 p, vec2 a, vec2 b, vec2 c, float width, float gain) {
	float d = min(edge(a,b,p),min(edge(b,c,p),edge(c,a,p)));
	float coverage = smoothstep(-width,width,d);
	vec2 center = ((a+b+c)/3.0-vec2(597.0,557.0))/1400.0;
	float travel = length(center-pulse_origin);
	float t = seconds-0.82*travel;
	float flash = smoothstep(0.0,0.105,t)*(1.0-smoothstep(0.105,0.34,t));
	return coverage*gain*flash*(1.0-1.6*travel);
}

void fragment() {
	vec4 c = texture(TEXTURE,UV);
	if(kind == 0) {
		// Invert bake_treasures' 75% fit, including integer rounding at both icon sizes.
		vec2 size = 1.0/TEXTURE_PIXEL_SIZE;
		vec2 crop = vec2(867.0,1050.0);
		vec2 extent = round(crop*size.y*0.75/crop.y);
		vec2 point = (UV*size-floor((size-extent)*0.5))/extent*crop+vec2(188.0,110.0);
		float w = 0.53*crop.y/extent.y;
		// Shared corners of the painted planes. No extra contour or moving UVs.
		vec2 a = vec2(357,340), b = vec2(556,399), notch = vec2(674,555);
		vec2 d = vec2(744,478), e = vec2(838,488), tip = vec2(713,826);
		vec2 g = vec2(487,626), h = vec2(334,517), hub = vec2(600,582);
		float light = glint(point,a,b,h,w,0.83)
			+ glint(point,h,b,hub,w,1.10)
			+ glint(point,h,hub,g,w,0.61)
			+ glint(point,b,notch,hub,w,0.66)
			+ glint(point,notch,d,e,w,0.92)
			+ glint(point,hub,e,tip,w,0.97)
			+ glint(point,g,hub,tip,w,0.73);
		c.rgb += vec3(0.66,0.165,0.09)*strength*min(light,1.0);
	} else if(kind == 1) {
		float t = mod(seconds,18.0)/6.0;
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
		float angle = TAU*smoothstep(0.0,2.4,seconds);
		vec2 axle = vec2(110.5,207.5);
		vec2 q = UV*vec2(480.0,320.0)-axle;
		float r = length(q);
		vec2 coord = (turn(q,-angle)+axle)/vec2(480.0,320.0);
		vec4 spokes = textureGrad(TEXTURE,coord,dFdx(UV),dFdy(UV));
		c = mix(c,spokes,smoothstep(20.0,24.0,r)*(1.0-smoothstep(67.0,71.0,r)));
	} else if(kind == 4) {
		// Reveal two narrow gold eyes through the resting lids, then let them close.
		float awake = smoothstep(0.0,0.92,seconds)*(1.0-smoothstep(1.48,2.6,seconds));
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
		vec2 coord = turn(q,-seconds*TAU/72.0)+center;
		// The hand-painted central star sits slightly below the dial axle.
		// Spin it inside the brass ring in dial space so the sun stays intact.
		vec2 hub = vec2(0.506,0.532);
		vec2 inner = coord-hub;
		if (length(inner)<0.154) {
			coord = turn(inner,seconds*TAU/24.0)+hub;
		}
		vec4 dial = textureGrad(TEXTURE,coord,dFdx(UV),dFdy(UV));
		c = mix(dial,c,smoothstep(0.406,0.413,r));
	}
	COLOR = c;
}
