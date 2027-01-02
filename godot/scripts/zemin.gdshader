shader_type canvas_item;
// Zemin (belge Godot › Grafik-6): karo haritasını ekran kartında okur. Her noktada çevredeki 9 karodan en ağır basan tür
// kazanır; basamaklı karo kenarları kıvrılan kıyılara ve çim sınırlarına dönüşür. Ayrıntı yarım dünya pikseline yaslanır.
uniform sampler2D harita : filter_nearest;                       // R: tür × 8 + çeşit
uniform sampler2D kara : filter_linear_mipmap;                   // R: kara 1, su 0; mip basamakları kıyıya uzaklık gibi kullanılır
uniform sampler2DArray doku : filter_nearest, repeat_enable;     // türün kendi sırasında (0-19); dokusu olmayan tür eski karo setinden
uniform sampler2D eski : filter_nearest;                         // öbür türlerin karo seti (tür satır, çeşit sütun)
uniform sampler2D gurultu : filter_linear, repeat_enable;
uniform ivec2 boy = ivec2(790, 568);
uniform vec2 kose = vec2(0.0);
uniform bool ayrintili = true;
uniform int dokulu = 63;          // dokusu olan türler (ikili bayrak)
uniform vec3 pirilti = vec3(1.0);
uniform float pirilti_ok = 0.5;
uniform float pirilti_esik = 0.90;     // düştükçe sıklaşır
varying vec2 yer;

void vertex() { yer = VERTEX; }

float h2(vec2 p) {
	uvec2 q = uvec2(ivec2(p) + 32768);
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 15u)) * 2246822519u;
	return float((n ^ (n >> 13u)) & 65535u) / 65535.0;
}
bool su(int k) { return (k >= 3 && k <= 5) || k == 10; }
bool cim(int k) { return k == 0 || k == 1 || k == 6 || k == 7; }

vec3 kare(int k, int v, vec2 p) {
	if (ayrintili && ((dokulu >> k) & 1) == 1) return texture(doku, vec3(p / 128.0, float(k))).rgb;
	vec2 i = mod(floor(p), 16.0);
	return texelFetch(eski, ivec2(v * 16 + int(i.x), k * 16 + int(i.y)), 0).rgb;
}
// kara haritasının bir mip basamağı, küp eğrisiyle yumuşatılmış (düz ek çizgileri görünmez)
float yumusak(vec2 g, float lod) {
	vec2 b = vec2(max(boy >> int(lod), ivec2(1)));
	vec2 u = g / vec2(boy) * b - 0.5;
	vec2 i = floor(u); vec2 f = u - i;
	vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0;
	vec2 w1 = (4.0 - 6.0 * f * f + 3.0 * f * f * f) / 6.0;
	vec2 w3 = f * f * f / 6.0;
	vec2 a = w0 + w1; vec2 c = 1.0 - a;
	vec2 p0 = (i - 0.5 + w1 / a) / b;
	vec2 p1 = (i + 1.5 + w3 / c) / b;
	return (textureLod(kara, p0, lod).r * a.x + textureLod(kara, vec2(p1.x, p0.y), lod).r * c.x) * a.y
		+ (textureLod(kara, vec2(p0.x, p1.y), lod).r * a.x + textureLod(kara, p1, lod).r * c.x) * c.y;
}

void fragment() {
	vec2 p = (floor(yer * 2.0) + 0.5) * 0.5;
	vec2 yp = p - kose;
	vec2 dal = vec2(texture(gurultu, p / 190.0).r, texture(gurultu, p / 190.0 + 0.37).r) - 0.5;
	vec2 g = yp / 16.0 + dal * 0.9;
	ivec2 c = ivec2(floor(g));
	vec2 f = g - vec2(c) - 0.5;
	vec3 ax = vec3(0.5 * (0.5 - f.x) * (0.5 - f.x), 0.75 - f.x * f.x, 0.5 * (0.5 + f.x) * (0.5 + f.x));
	vec3 ay = vec3(0.5 * (0.5 - f.y) * (0.5 - f.y), 0.75 - f.y * f.y, 0.5 * (0.5 + f.y) * (0.5 + f.y));
	int kk[9]; float ag[9];
	bool tek = true;
	float kr = 0.0; float kum = 0.0; float yesil = 0.0;
	float tutam = h2(vec2(floor(p.x * 2.0), floor(p.y / 3.0)));
	for (int i = 0; i < 9; i++) {
		int kx = i % 3; int ky = i / 3;
		int kv = int(texelFetch(harita, clamp(c + ivec2(kx - 1, ky - 1), ivec2(0), boy - 1), 0).r * 255.0 + 0.5) >> 3;
		float a = ax[kx] * ay[ky];
		kk[i] = kv;
		if (!su(kv)) kr += a;
		if (cim(kv)) yesil += a;
		if (kv == 2 || kv == 11 || kv >= 19) kum += a;
		ag[i] = cim(kv) ? a * (0.92 + tutam * 0.42) : a;
		if (kv != kk[0]) tek = false;
	}
	int k = kk[4]; float en = 1.0; float iki = 0.0;
	if (!tek) {
		en = -1.0;
		for (int i = 0; i < 9; i++) {
			float s = 0.0;
			for (int j = 0; j < 9; j++) if (kk[j] == kk[i]) s += ag[j];
			if (kk[i] == k && en >= 0.0) { en = max(en, s); continue; }
			if (s > en) { iki = max(iki, en); en = s; k = kk[i]; }
			else iki = max(iki, s);
		}
		// kara ile su arasında karar tek eşikten verilir: köpük tam kıyıyı izler
		bool islak = kr < 0.5;
		if (su(k) != islak) {
			float e2 = -1.0;
			for (int i = 0; i < 9; i++) if (su(kk[i]) == islak && ag[i] > e2) { e2 = ag[i]; k = kk[i]; }
		}
	}
	vec2 karo = floor(yp / 16.0);
	int oz = int(texelFetch(harita, clamp(ivec2(karo), ivec2(0), boy - 1), 0).r * 255.0 + 0.5);
	int v = (oz >> 3) == k ? (oz & 7) : int(h2(karo) * 7.99);
	float t = TIME;
	float yavas = texture(gurultu, p / 420.0).r;
	float nefes = 0.5 + 0.5 * sin(t * 0.9 + yavas * 14.0);
	vec3 r;
	if (su(k)) {
		bool deniz = k != 3 && k != 10;
		vec2 akis = vec2(sin(t * 0.55 + p.y * 0.045), sin(t * 0.42 + p.x * 0.038)) * 2.0 + (deniz ? vec2(t * 1.6, t * 0.7) : vec2(t * 7.0, 0.0));
		vec2 s = (floor((p - akis) * 2.0) + 0.5) * 0.5;
		vec2 gs = yp / 16.0 + dal * 2.5;
		if (deniz) {
			float acik = 1.0 - yumusak(gs, 2.0);
			float uzak = 1.0 - yumusak(gs, 4.0);
			float der = smoothstep(0.5, 1.0, acik * 0.45 + uzak * 0.55);
			// iki tonun arası noktalı geçişle: piksel sanatı kalır
			float nok = (mod(floor(p.x * 2.0) + floor(p.y * 2.0), 2.0) - 0.5) * 0.05;
			r = mix(kare(5, v, s), kare(4, v, s), clamp(floor((der + nok) * 9.0) / 8.0, 0.0, 1.0));
			r *= mix(vec3(1.04, 1.06, 1.02), vec3(0.80, 0.86, 0.95), smoothstep(0.72, 1.0, uzak));
		} else {
			r = kare(k, v, k == 3 ? s : p);
			r *= mix(1.08, 0.84, smoothstep(0.35, 0.85, 1.0 - yumusak(gs, 1.0)));
		}
		// dipteki kum sığda görünür
		if (kum > 0.02) r = mix(r, kare(2, v, p) * vec3(0.62, 0.92, 0.95), smoothstep(0.10, 0.5, kr) * 0.62);
		// ışık ağı
		float a1 = texture(gurultu, p * vec2(1.0, 1.7) / 150.0 + vec2(t * 0.011, t * 0.006)).r;
		float a2 = texture(gurultu, p * vec2(1.0, 1.7) / 118.0 - vec2(t * 0.009, -t * 0.008) + 0.5).r;
		float ag2 = 1.0 - smoothstep(0.0, 0.035, abs(a1 - a2));
		r += ag2 * (k == 10 ? 0.03 : mix(0.055, 0.15, smoothstep(0.0, 0.4, kr))) * vec3(0.75, 1.0, 1.0);
		// köpük: kıyıda sabit ince çizgi, önünde gelip giden ikinci çizgi
		float kopuk = k == 10 ? 0.25 : (deniz ? 0.9 : 0.5);
		float dan = texture(gurultu, p / 46.0 + t * 0.012).r;
		if (kr > 0.455 - 0.03 * nefes) r = mix(r, vec3(0.95, 0.99, 1.0), kopuk);
		else if (deniz) {
			float ye = mix(0.12, 0.40, nefes);
			if (abs(kr - ye) < 0.022 + 0.02 * nefes && dan > 0.42) r = mix(r, vec3(0.93, 0.98, 1.0), 0.30 + 0.35 * nefes);
			else if (kr > ye && dan > 0.56) r = mix(r, vec3(1.0), 0.20);
		}
		// parıltı: günün saatine göre renk
		vec2 hc = floor(p / 5.0);
		float hs = h2(hc);
		if (hs > pirilti_esik && k != 10) {
			float yan = pow(max(0.0, sin(t * (0.9 + hs) + hs * 900.0)), 14.0);
			vec2 ic = abs(p - (hc + 0.5) * 5.0);
			if (ic.x + ic.y * 2.0 < 1.6 * yan) r = mix(r, pirilti, pirilti_ok * yan);
		}
	} else {
		r = kare(k, v, p);
		// geniş ton farkı: çim ve kum tekdüze görünmez
		float b = texture(gurultu, p / 1100.0).r - 0.5;
		float b2 = texture(gurultu, p / 370.0 + 0.2).r - 0.5;
		r *= 1.0 + b * 0.30 + b2 * 0.16;
		r = mix(r, r * vec3(1.10, 1.02, 0.80), clamp(b * 1.6 + 0.25, 0.0, 0.55) * (cim(k) ? 1.0 : 0.2));
		if (!tek) {
			float pay = en - iki;
			if (cim(k) && yesil > 0.98) { if (pay < 0.12) r *= 0.93; }
			else if (cim(k)) { if (pay < 0.10) r *= 0.74; else if (pay < 0.17) r *= 1.07; }
			else if (pay < 0.22 && kr > 0.98) r *= mix(0.80, 1.0, pay / 0.22);     // çimin kuma düşen gölgesi
			// ıslak kum: dalga çekildikçe kurur
			float isl = 1.0 - kr;
			if (!cim(k)) r *= mix(vec3(1.0), vec3(0.74, 0.76, 0.80), smoothstep(0.20 + 0.12 * nefes, 0.27 + 0.13 * nefes, isl));
			else if (isl > 0.30) r *= 0.80;
		}
	}
	COLOR = vec4(r, 1.0);
}
