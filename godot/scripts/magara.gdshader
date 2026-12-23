shader_type canvas_item;
// Mağaranın içi (belge Godot › Grafik-10): kendi resminden okunur. Karoların ton farkı eşitlenir, basamaklı duvar kenarı kıvrılır,
// kuzey duvarının yüzü görünür, duvar dibine gölge düşer.
uniform sampler2D zemin : filter_nearest;      // R: yürünen kare 1, duvar 0
uniform sampler2D ort : filter_nearest;        // karonun kendi ortalama rengi
uniform sampler2D hedef : filter_nearest;      // çevresindeki zemin karolarının ortalaması
uniform sampler2D gurultu : filter_linear, repeat_enable;
uniform vec3 duvar : source_color;
uniform vec3 yuz : source_color;
uniform vec3 kenar : source_color;
const ivec2 SON = ivec2(79);

float acik(vec2 g) {
	ivec2 c = ivec2(floor(g)); vec2 f = g - vec2(c) - 0.5;
	vec3 ax = vec3(0.5 * (0.5 - f.x) * (0.5 - f.x), 0.75 - f.x * f.x, 0.5 * (0.5 + f.x) * (0.5 + f.x));
	vec3 ay = vec3(0.5 * (0.5 - f.y) * (0.5 - f.y), 0.75 - f.y * f.y, 0.5 * (0.5 + f.y) * (0.5 + f.y));
	float m = 0.0;
	for (int i = 0; i < 9; i++) m += texelFetch(zemin, clamp(c + ivec2(i % 3 - 1, i / 3 - 1), ivec2(0), SON), 0).r * ax[i % 3] * ay[i / 3];
	return m;
}
vec3 ton(vec2 g) {
	vec2 u = g - 0.5; ivec2 c = ivec2(floor(u)); vec2 f = fract(u);
	vec3 a = mix(texelFetch(hedef, clamp(c, ivec2(0), SON), 0).rgb, texelFetch(hedef, clamp(c + ivec2(1, 0), ivec2(0), SON), 0).rgb, f.x);
	vec3 b = mix(texelFetch(hedef, clamp(c + ivec2(0, 1), ivec2(0), SON), 0).rgb, texelFetch(hedef, clamp(c + ivec2(1), ivec2(0), SON), 0).rgb, f.x);
	return mix(a, b, f.y);
}

void fragment() {
	vec2 p = (floor(UV * 2560.0) + 0.5) * 0.5;
	vec2 k = p / 16.0;
	vec2 g = k + (vec2(texture(gurultu, p / 150.0).r, texture(gurultu, p / 150.0 + 0.37).r) - 0.5) * 1.1;
	ivec2 c = ivec2(floor(k));
	bool yurunur = texelFetch(zemin, c, 0).r > 0.5;
	float m = acik(g);
	vec3 r;
	if (m > 0.5) {
		r = ton(k);
		if (yurunur) r += COLOR.rgb - texelFetch(ort, c, 0).rgb;
		r *= mix(0.55, 1.0, smoothstep(0.5, 0.78, m)) * mix(0.72, 1.0, smoothstep(0.3, 0.75, acik(g - vec2(0.0, 0.7))));
	} else {
		float a = acik(g + vec2(0.0, 0.8));      // hemen altı zeminse duvarın yüzü görünür
		r = duvar * smoothstep(0.0, 0.3, m);
		if (a > 0.5) r = mix(kenar, yuz * mix(0.72, 1.0, smoothstep(0.5, 0.2, m)), smoothstep(0.5, 0.62, a));
	}
	COLOR = vec4(r, 1.0);
}
