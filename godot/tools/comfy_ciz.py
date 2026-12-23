"""ComfyUI'ye (bu bilgisayar) resim çizdirir; aynı anda en çok 2 iş (CLAUDE.md kuralı). python tools/comfy_ciz.py isler.json çıktı_klasörü
isler.json: [{"ad": "...", "istem": "...", "w": 1536, "h": 864, "tohum": 1}]"""
import json, os, sys, time, urllib.request
U = 'http://127.0.0.1:8188'
def al(yol, veri=None):
    r = urllib.request.Request(U + yol, json.dumps(veri).encode() if veri is not None else None, {'Content-Type': 'application/json'})
    return urllib.request.urlopen(r, timeout=30).read()
def akis(i):
    n = lambda t, **k: {'class_type': t, 'inputs': k}
    return {'1': n('UNETLoader', unet_name=UNET, weight_dtype='default'),
            '2': n('LoraLoaderModelOnly', model=['1', 0], lora_name=LORA, strength_model=i.get('lora', 1.0)),
            '3': n('ModelSamplingAuraFlow', model=['2', 0], shift=3.0),
            '4': n('CLIPLoader', clip_name=CLIP, type='lumina2'), '5': n('VAELoader', vae_name=VAE),
            '6': n('CLIPTextEncode', clip=['4', 0], text=i['istem']), '7': n('ConditioningZeroOut', conditioning=['6', 0]),
            '8': n('EmptySD3LatentImage', width=i.get('w', 1536), height=i.get('h', 864), batch_size=1),
            '9': n('KSampler', model=['3', 0], positive=['6', 0], negative=['7', 0], latent_image=['8', 0], seed=i.get('tohum', 1), steps=9, cfg=1.0, sampler_name='euler', scheduler='simple', denoise=1.0),
            '10': n('VAEDecode', samples=['9', 0], vae=['5', 0]), '11': n('SaveImage', images=['10', 0], filename_prefix='purple/' + i['ad'])}
def bul(tur, alan, parca):
    d = json.loads(al('/object_info/' + tur))[tur]['input']['required'][alan]
    L = d[0] if isinstance(d[0], list) else d[1]['options']
    return next(x for x in L if parca in x)
UNET, LORA = bul('UNETLoader', 'unet_name', 'z_image_turbo_bf16'), bul('LoraLoaderModelOnly', 'lora_name', 'pixel_art_style_z_image')
CLIP, VAE = bul('CLIPLoader', 'clip_name', 'qwen_3_4b'), bul('VAELoader', 'vae_name', 'ae.safetensors')
isler = json.load(open(sys.argv[1], encoding='utf-8')); cik = sys.argv[2]; os.makedirs(cik, exist_ok=True)
bekle = {}
while isler or bekle:
    while isler and len(bekle) < 2:
        i = isler.pop(0)
        bekle[json.loads(al('/prompt', {'prompt': akis(i), 'front': True}))['prompt_id']] = i['ad']
    time.sleep(2)
    for p in list(bekle):
        h = json.loads(al('/history/' + p)).get(p)
        if not h: continue
        ad = bekle.pop(p)
        R = [r for o in h['outputs'].values() for r in o.get('images', [])]
        for r in R:
            open(os.path.join(cik, ad + '.png'), 'wb').write(al('/view?filename=%s&subfolder=%s&type=%s' % (r['filename'], r['subfolder'], r['type'])))
        print(ad, 'tamam' if R else h['status'], flush=True)
