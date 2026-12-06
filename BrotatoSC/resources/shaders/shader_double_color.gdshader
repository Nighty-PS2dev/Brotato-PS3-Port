shader_type canvas_item;
render_mode unshaded;

uniform vec4 color_A : hint_color = vec4(0.000000, 0.000000, 0.000000, 1.000000);
uniform vec4 color_B : hint_color = vec4(1.000000, 1.000000, 1.000000, 1.000000);

void fragment() {
// Input:2

// Texture:9
	vec4 color_text;
	float n_out9p1;
	{
		vec4 TEXTURE_tex_read = texture(TEXTURE, UV.xy);
		color_text = TEXTURE_tex_read.rgba;
		n_out9p1 = TEXTURE_tex_read.a;
	}

	vec4 color_text_A = color_A.rgba * (vec4(1.0, 1.0, 1.0, 1.0) -  vec4(color_text.r,color_text.g,color_text.b,0.0) );
	color_text_A.a = color_A.a * (1.0-color_text.r);
	vec4 color_text_B = color_B.rgba * color_text;
	color_text_B.a = color_B.a* color_text.r;

// Output:0
	COLOR.rgb = vec3(color_text_A.r, color_text_A.g, color_text_A.b)  + vec3(color_text_B.r, color_text_B.g, color_text_B.b );
	COLOR.a = (color_text_A.a + color_text_B.a) * color_text.a;

}
