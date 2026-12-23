shader_type canvas_item;
uniform float seconds;
uniform int kind;
uniform bool mythical;

// Move the separate parts in texture space so each casts its own contact shadow.
vec2 source_uv(vec2 p) {
	if (mythical) {
		float beat = 0.5 + 0.5*sin(seconds*TAU/4.0 + float(kind)*2.1);
		if (kind == 0 && p.y < 0.266) {
			p.y += 0.045*beat;
			p.x -= 0.013*sin(seconds*TAU/4.0);
		} else if (kind == 1) {
			if (p.y < 0.51) {
				p.y += 0.024*beat;
			} else {
				p.x -= sign(p.x-0.5)*(0.012+0.026*beat);
				p.y -= 0.012+0.023*beat;
			}
		} else if (kind == 2) {
			float seam = mix(0.65,0.62,smoothstep(0.44,0.49,p.y));
			seam += 0.031*smoothstep(0.49,0.55,p.y)-0.055*smoothstep(0.55,0.65,p.y);
			if (p.x > seam) {
				p += vec2(-0.057,0.044)*beat;
			}
		}
	}
	return p;
}

vec4 sample_part(sampler2D tex, vec2 p) {
	vec2 uv = source_uv(p);
	vec4 c = textureGrad(tex,uv,dFdx(p),dFdy(p));
	if (mythical && kind == 0 && p.y < 0.266 && uv.y > 0.264) { c.a = 0.0; }
	if (mythical && kind == 1) {
		if ((p.y < 0.51) != (uv.y < 0.51) || (p.y > 0.51 && (p.x-0.5)*(uv.x-0.5)<0.0)) { c.a = 0.0; }
	}
	if (mythical && kind == 2 && length(p-uv)>0.0) {
		if (length(uv-source_uv(uv))<0.00001) { c.a = 0.0; }
	}
	return c;
}

void fragment() {
	vec4 c = sample_part(TEXTURE,UV);
	float shadow = 0.0;
	for(int y=-1;y<=1;y++){
		for(int x=-1;x<=1;x++){
			vec2 delta = (vec2(1.0,1.8)+vec2(float(x),float(y))*1.25)/60.0;
			float w = (x==0?2.0:1.0)*(y==0?2.0:1.0);
			shadow += (1.0-shadow)*sample_part(TEXTURE,UV-delta).a*0.016*w;
		}
	}
	if (!mythical) {
		float t = mod(seconds + float(kind)*4.0, 6.0);
		float shine = 1.0-smoothstep(0.0,0.104,abs(UV.x+UV.y*0.36-(t*1.52-0.14)));
		c.rgb += vec3(0.41,0.32,0.17)*shine*smoothstep(0.32,0.82,c.r);
	} else if (kind == 0) {
		for(int i=0;i<3;i++){
			float t = fract(seconds*0.5 + float(i)/3.0);
			vec2 center = vec2(0.5+0.052*sin(t*TAU),0.715-t*0.40);
			float r = 0.037*(1.0-t*0.48);
			float d = distance(UV,center);
			vec3 drop = mix(vec3(0.0,0.43,0.39),vec3(0.28,1.0,0.85),smoothstep(0.0,r,d));
			drop += 0.65*(1.0-smoothstep(0.0,r*0.47,distance(UV,center-r*0.3)));
			float a = (1.0-smoothstep(r-0.006,r,d))*(1.0-smoothstep(0.87,1.0,t));
			c = mix(c,vec4(drop,1.0),a);
		}
	} else if (kind == 1) {
		vec2 u = source_uv(UV);
		float edge = min(abs(u.y-0.51),u.y>0.6?abs(u.x-0.5):1.0);
		c.rgb = mix(c.rgb,vec3(1.0,0.79,0.32),1.0-smoothstep(0.005,0.018,edge));
		vec2 center = vec2(0.5,0.35)+0.062*vec2(cos(seconds*PI),sin(seconds*PI));
		c.rgb += vec3(0.50,0.67,0.65)*(1.0-smoothstep(0.0,0.04,distance(source_uv(UV),center)));
	}
	shadow *= 1.0-c.a;
	COLOR = vec4((c.rgb*c.a+vec3(0.13,0.07,0.03)*shadow)/max(0.0001,c.a+shadow),c.a+shadow);
}
