shader_type canvas_item;
void fragment() {
	vec4 col = texture(TEXTURE, UV);
	col.rgb += .35 * max(vec3(0.), vec3(.86,.835,.80) - col.rgb);
	COLOR = col;
}
