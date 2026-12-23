// Match the garden's 640 × 360 texel grid. The painted mountains stay intact.
shader_type canvas_item;
render_mode unshaded;

uniform float hour = 17.5;
uniform vec4 haze : source_color;
uniform float amount;
uniform float blur;

float hash(vec2 p) {
	return fract(sin(dot(mod(p, 321.0), vec2(12.989, 78.233))) * 43758.54);
}

void fragment() {
	vec2 px = floor(UV * vec2(640., 360.));
	vec4 far = texture(TEXTURE, (px + .5) * TEXTURE_PIXEL_SIZE);
	float daylight = max(0., cos((hour - 12.) * .2617994));
	float night = smoothstep(0., .65, -cos((hour - 12.) * .2617994));
	float sunset = 1. - smoothstep(0., .77, daylight);
	float t = smoothstep(-26., 111., px.y);
	vec3 blue = mix(vec3(.085, .21, .49), vec3(.94, .91, .74), t);
	vec3 flame = mix(vec3(.13, .045, .23), vec3(1.15, .5, .17), t);
	vec3 sky = mix(mix(blue, flame, sunset), mix(vec3(.008, .011, .073), vec3(.095, .21, .38), t), night);
	// A high moon and a low, amber sun. Keep the disc clear of the central turn queue.
	float phase = hour * .2617994;
	vec2 center = vec2(326. - 88. * sin(phase) - 83. * cos(phase), 60. + 6. * cos(phase));
	float disk = smoothstep(.0, .12, abs(cos(phase)));
	float d = length(px-center);
	vec3 glow = mix(vec3(1., .35, .075), vec3(.28, .48, .9), night);
	sky += glow * (.74*exp(-d*.026) + .25*exp(-d*.007)) * disk;
	if (d < mix(30., 21., night)) {
		sky = mix(sky, mix(vec3(2.5, 1.85, .81), vec3(1.1, 1.4, 1.85), night), disk);
	}
	// Thin, broken banks of cloud cut through the disc.
	vec2 strip = vec2(floor((px.x - TIME * 1.6) / 37.), px.y);
	float cloud = hash(strip);
	if (cloud > .84 && px.y > 24.) {
		sky = mix(sky, mix(vec3(1., .62, .36), vec3(.27, .32, .58), night), .28);
	}
	sky += vec3(step(.997, hash(px)) * night * (.4+.3*sin(TIME*2.+px.x)));
	float v = dot(far.rgb, vec3(.25, .55, .20));
	vec3 shade = mix(vec3(.035, .084, .145), vec3(.107, .046, .133), sunset);
	vec3 light = mix(vec3(.76, .92, .96), vec3(1., .64, .43), sunset);
	shade = mix(shade, vec3(.018, .018, .082), night);
	light = mix(light, vec3(.13, .26, .43), night);
	vec3 cliffs = mix(shade, light, smoothstep(.035, .98, v));
	cliffs += glow * exp(-d*.021) * .68;
	cliffs += (far.rgb - v) * .36;
	cliffs = mix(cliffs, haze.rgb, .24*amount);
	// Windows in the distant shrine roofs.
	if (night > 0.0 && far.r > 1.42*far.g && far.r > .1 && hash(px) > .56) {
		cliffs += vec3(1., .49, .09)*night;
	}
	COLOR = vec4(mix(sky, cliffs, far.a), 1.);
}
