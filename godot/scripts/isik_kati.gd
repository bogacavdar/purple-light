extends CanvasLayer
## Işık katı (belge Godot › Grafik-8): dünyanın üstünde, arayüzün altında tek geçiş. Parlak yerler çevresine ışık taşırır (gece çok,
## gündüz az), gündüz yere yavaş bulut gölgeleri düşer, sabah ve akşam altın ışık yandan süzülür, köşeler hafifçe koyulaşır.
## Görüntüyü oynatmaz, bulanıklaştırmaz.

const GOLGELENDIRICI := """
shader_type canvas_item;
uniform sampler2D ekran_r : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D gurultu : filter_linear, repeat_enable;
uniform float parla = 0.1;
uniform float esik = 0.7;
uniform float bulut = 0.0;
uniform float altin = 0.0;
uniform float yan = -1.0;
uniform float gece = 0.0;
uniform float hasar = 0.0;
uniform vec2 kam = vec2(0.0);
uniform vec2 alan = vec2(400.0, 240.0);
vec3 fazla(vec3 c) { float l = max(c.r, max(c.g, c.b)); return c * smoothstep(esik, 1.0, l); }
void fragment() {
	vec3 c = textureLod(ekran_r, SCREEN_UV, 0.0).rgb;
	vec3 h = fazla(textureLod(ekran_r, SCREEN_UV, 2.0).rgb) * 0.30 + fazla(textureLod(ekran_r, SCREEN_UV, 3.5).rgb) * 0.35
		+ fazla(textureLod(ekran_r, SCREEN_UV, 5.0).rgb) * 0.35;
	vec2 w = kam + SCREEN_UV * alan;
	if (bulut > 0.0) {
		float b = texture(gurultu, (w + vec2(TIME * 5.0, TIME * 1.6)) / 2600.0).r * 0.8 + texture(gurultu, (w.yx + vec2(TIME * 2.0, TIME * 6.0)) / 1100.0).r * 0.2;
		c *= mix(vec3(1.0), vec3(0.80, 0.85, 0.93), smoothstep(0.48, 0.70, b) * bulut);
	}
	// açık ve koyu arasını hafif aç, rengi canlandır
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(vec3(l), c, 1.04);
	c = mix(c, c * c * (3.0 - 2.0 * c), 0.12 * (1.0 - gece));
	c += h * parla;
	vec2 m = SCREEN_UV - 0.5;
	if (altin > 0.0) {
		float s = smoothstep(1.15, 0.0, distance(SCREEN_UV, vec2(0.5 + 0.62 * yan, -0.12)));
		c += vec3(1.0, 0.58, 0.24) * s * s * 0.42 * altin;
	}
	c *= 1.0 - smoothstep(0.34, 0.86, length(m)) * mix(0.22, 0.38, gece);
	c = mix(c, vec3(0.42, 0.02, 0.02), smoothstep(0.30, 0.78, length(m)) * hasar);
	COLOR = vec4(c, 1.0);
}
"""

var oyun
var kare := ColorRect.new()
var mat := ShaderMaterial.new()
var yavas := 0.0      # telefonda kare hızı düşük kaldığı süre; 5 saniyeyi bulursa kat kapanır

func kur(o) -> void:
	oyun = o
	layer = 0
	mat.shader = Shader.new(); mat.shader.code = GOLGELENDIRICI
	mat.set_shader_parameter("gurultu", o.zemin.mat.get_shader_parameter("gurultu"))
	kare.material = mat
	kare.set_anchors_preset(Control.PRESET_FULL_RECT)
	kare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(kare)

func _process(d: float) -> void:
	if yavas < 5.0 and DisplayServer.is_touchscreen_available() and Time.get_ticks_msec() > 15000:
		yavas = yavas + d if Engine.get_frames_per_second() < 40.0 else 0.0
	kare.visible = yavas < 5.0 and not oyun.basta and oyun.arena == null and not oyun.ev.acik
	if not kare.visible: return
	var mag: bool = oyun.magara.icinde
	var k: float = 1.0 if mag else oyun.zaman.karanlik()
	var g: float = 0.0 if mag else oyun.zaman.altin() * (1.0 - oyun.hava.kapali())
	mat.set_shader_parameter("gece", k)
	mat.set_shader_parameter("parla", 0.24 if mag else lerpf(0.10, 0.38, k) + 0.12 * g)
	mat.set_shader_parameter("esik", lerpf(0.72, 0.42, k))
	mat.set_shader_parameter("bulut", 0.0 if mag else (1.0 - k) * (1.0 - oyun.hava.kapali()) * (1.0 - 0.5 * g))
	mat.set_shader_parameter("altin", g)
	mat.set_shader_parameter("hasar", 0.55 * oyun.oyuncu.yara)
	mat.set_shader_parameter("yan", 1.0 if oyun.zaman.dk < 720.0 else -1.0)
	var t: Transform2D = oyun.get_viewport().get_canvas_transform().affine_inverse()
	mat.set_shader_parameter("kam", t.origin)
	mat.set_shader_parameter("alan", oyun.get_viewport().get_visible_rect().size * t.get_scale())
