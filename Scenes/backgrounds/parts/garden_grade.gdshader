// Canvas HDR is linear. Preserve dark plum shadows without crushing the sprite outlines.
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, filter_nearest;
uniform float vignette;
uniform float split;
uniform vec4 cool : source_color;
uniform vec4 warm : source_color;

void fragment() {
	vec2 p = SCREEN_UV;
	vec3 c = texture(screen_tex, p).rgb;
	float lum = dot(c, vec3(.26, .60, .14));
	float rim = smoothstep(.28, .75, length((p-.5)*vec2(1., .83)));
	vec3 tone = mix(cool.rgb, warm.rgb, smoothstep(.03, .68, lum));
	c *= mix(vec3(1.), tone, split*.45);
	c += vec3(.012, .012, .031)*(1.-smoothstep(.0, .19, lum));
	c *= 1. - rim*vignette;
	COLOR = vec4(c, 1.);
}
