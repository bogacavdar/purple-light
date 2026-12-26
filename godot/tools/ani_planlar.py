"""ACT 1 anılarının tam ekran planları: anı → [(plan, söylenen satırlar, istem)]. Kişi tarifleri ayrı; görünüş ya da çift değişince
yalnızca E/K değişir, planlar aynı kalır. python tools/ani_planlar.py isler.json [tohum] [plan ...] → comfy_ciz.py için iş listesi."""
import json, sys
ST = "detailed 16-bit pixel art, cozy romantic indie game cutscene, crisp pixels, rich warm colors, expressive faces, "
SON = ". No text, no letters"
E = "a grown man aged 26 with fair skin, short brown hair and brown eyes"
K = "a grown woman aged 26 with fair skin, long flowing bright red hair and warm amber brown eyes"
EG, KG = " wearing a plain golden yellow t-shirt and blue-grey trousers", " wearing a modest light sky-blue summer dress with short sleeves and a plain round neckline up to the collarbones"
EK, KK = " wearing a golden yellow winter coat and a scarf", " wearing a light sky-blue winter coat, a scarf and white mittens"
e, k, ek, kk = E + EG, K + KG, E + EK, K + KK
ks = K + " wearing a light sky-blue t-shirt and long navy sport trousers"
PL = {
"Sınıfta bir doğum günü": [
 ("sinif_a", [0, 1], f"sunny university classroom, {k} cuts a round birthday cake with lit candles on a desk, happy classmates, boys and girls in different colorful clothes, around her clapping, blackboard and big windows behind"),
 ("sinif_b", [2], f"sunny university classroom, one single red haired woman, {k}, stands behind a desk, smiles warmly and hands a small plate with a slice of cake to a young man with black hair and a green shirt, an empty cake tray with only crumbs on the desk in front of her"),
 ("sinif_c", [3], f"close-up portrait, {k}, gentle warm smile, sitting beside a bright classroom window, golden sunlight glowing through her hair, dust motes in the light")],
"Voleybol": [
 ("voley_a", [0, 1], f"outdoor school volleyball court on a sunny day, {e} stands confidently in front of the net pointing at himself with his thumb with a cocky grin, {ks} stands beside him with crossed arms, amused, friends in the background"),
 ("voley_b", [2], f"funny moment, outdoor volleyball court, a volleyball bounces off the top of the head of {e}, his eyes squeezed shut, arms flailing, impact stars, sunny day"),
 ("voley_c", [3], f"dynamic action shot, {ks} jumps high above the volleyball net and spikes the ball powerfully, determined happy face, hair flying, sunny school court, blue sky"),
 ("voley_d", [4, 5], f"outdoor volleyball court, {ks} stands proudly holding a volleyball under her arm, teasing smile, looking down at {e} who sits on the ground tangled in the volleyball net, smiling shyly up at her, golden afternoon")],
"Konser": [
 ("konser_a", [0], "wide shot, outdoor summer night concert, huge stage with a band, colorful light beams, big crowd seen from behind with raised hands"),
 ("konser_b", [1, 2], f"outdoor summer night concert, {k} and {e} stand close together, turned toward each other, seen from the waist up, relaxed natural pose, both blushing with big shy smiles, eyes meeting in a secret sideways glance, purple and golden stage lights behind them, cheering crowd"),
 ("konser_c", [3], f"quiet street at night, {k} stands at the lit front door of a small house and waves goodbye, {e} stands on the garden path and looks back at her smiling, warm porch lamp, stars")],
"Açık hava sineması": [
 ("acikhava_a", [0], "wide shot, open-air cinema on a summer night, big glowing white screen, groups of friends on blankets on the grass with popcorn, string lights, stars"),
 ("acikhava_b", [1], f"open-air cinema at night, {k} sits alone on a blanket, an empty place with a cushion and popcorn next to her, she looks back over her shoulder longingly toward the entrance, glowing screen far behind"),
 ("acikhava_c", [2], f"close-up at night, {k} sits on a blanket and types on her smartphone, the phone light on her slightly sad gentle face, blurred string lights behind"),
 ("acikhava_d", [3], f"dark bedroom at night, {e} lies on his bed and reads a message on his glowing smartphone, surprised soft smile, moonlight through the window")],
"Maket ödevi": [
 ("maket_a", [0, 1], f"sunny school workshop in the afternoon, {k} sits at a big table full of tiny cardboard pieces, glue and rulers, sighing and tired, an unfinished cardboard model house in front of her"),
 ("maket_b", [2], f"sunny school workshop, {e} and {k} sit side by side at a table building a small cardboard model house together, he cuts cardboard, she draws with a ruler, both focused and happy"),
 ("maket_c", [3], f"golden sunset light through a workshop window, a finished small cardboard model house stands on the table in the foreground, behind the table {e} and {k} sit close shoulder to shoulder, both smile happily and look down at the little house")],
"Bir mesaj": [
 ("mesaj_a", [0, 1], f"dark bedroom at night, {e} sits on his bed holding a glowing smartphone with both hands, nervous face lit by the phone, moon and stars in the window, posters and a desk lamp"),
 ("mesaj_b", [2, 3], "close-up of a single smartphone held in one hand, the glowing screen fills the picture with empty chat speech bubbles and three dots, dark empty bedroom with a window, moon and stars far behind, nobody else in the room, soft purple light"),
 ("mesaj_c", [4], f"sunny day in a blossoming park, {k} runs into the arms of {e} and hugs him tightly, both with closed eyes and happy smiles, pink petals flying")],
"Otogarda": [
 ("otogar_a", [0], f"bus station at night, a big intercity bus with glowing windows waits at the platform behind them, warm platform lamps, wet asphalt reflections, {e} and {k} stand close facing each other in side view, her hands on his chest, sad tender goodbye look into each other's eyes, one suitcase on the ground next to him"),
 ("otogar_b", [1, 2], f"medium close-up at a bus station at night, {k} blushes deeply with a shy little smile, her eyes lowered, {e} stands close in front of her, holds both her hands and looks at her with a tender loving smile, a big bus with glowing windows behind them"),
 ("otogar_c", [3], f"close-up side view, {e} and {k} share a tender gentle first kiss with closed eyes, bus station at night, warm lamp light and soft glowing bus behind them")],
"Yağmurda şemsiye": [
 ("semsiye_a", [0], "wide shot, city street in heavy rain during the day, dark grey clouds, water streaming along the pavement, puddles with ripples, shop lights, a small kiosk, people running"),
 ("semsiye_b", [1], f"heavy rain on a city street, slim handsome {e}, wet hair, smiles while he takes a closed red umbrella from the old friendly seller of a small street kiosk with colorful umbrellas hanging, warm kiosk light, puddles"),
 ("semsiye_c", [2, 3, 4], f"medium shot, {e} holds a big red umbrella over himself and {k}, they stand very close together under it, dry, smiling at each other, heavy rain falls all around, puddles, city street")],
"Bisiklet": [
 ("bisiklet_a", [0, 1], f"three-quarter front view, wide shot, {e} and {k} ride two bicycles next to each other on a wide tree-lined road toward the viewer, he rides on the left lane, she rides on the right lane, a clear gap of road between the two bicycles, both of similar size, smiling, golden sunlight through the leaves"),
 ("bisiklet_b", [2], f"seen from behind, {e} and {k} ride bicycles side by side down a long tree-lined avenue into a big orange sunset, long shadows, falling leaves")],
"Waffle": [
 ("waffle_a", [0, 1], f"cozy small cafe, window table, {e} and {k} sit opposite each other, between them a huge waffle with chocolate sauce and strawberries, she points at the strawberries with a fork, playful, two cups"),
 ("waffle_b", [2, 3], f"cozy cafe with warm lamps, {e} on the left rests his chin on his hand and gazes at {k} with a dreamy happy loving smile, she sits on the right, blushes deeply, hides a shy smile behind her hand and looks away, a half eaten chocolate waffle with strawberries on the table between them"),
 ("waffle_c", [4], f"portrait in a cozy cafe, the whole head visible, {k} smiles innocently with open bright eyes, one small round brown chocolate spot on the tip of her nose, she holds a fork with a strawberry, a chocolate waffle on the table, warm light")],
"Peçeteden gül": [
 ("gul_a", [0], f"cozy cafe corner table, {e} carefully folds a white paper napkin with his fingers, {k} sits opposite and watches curiously with her chin in her hands"),
 ("gul_b", [1], "close-up on a cafe table, a beautiful origami rose flower made entirely of pure white paper napkin, white paper petals, white paper stem, held upright between the fingers of one hand, two coffee cups, warm lamp light, empty cafe behind, nobody in the background"),
 ("gul_c", [2, 3, 4], f"funny moment at a cozy cafe table, slim {k} sits behind the table, both hands hold up a crumpled messy torn white paper napkin, proud silly grin, cheeks blushing, a perfect white paper rose lies on the table next to small paper scraps"),
 ("gul_d", [5], f"cozy cafe table, {e} and {k} laugh out loud together with closed eyes, two steaming coffee cups and a white paper rose on the table")],
"Sinema biletleri": [
 ("bilet_a", [0], f"cinema hall, front view of red seats, {e} and {k} sit side by side sharing popcorn, faces lit by the bright flickering movie screen, she leans on his shoulder"),
 ("bilet_b", [1, 2], "close-up from above on a wooden table, an open wooden keepsake box full of neatly arranged colorful old cinema tickets, two hands with light sky-blue sleeves place one more golden ticket inside, warm lamp light, popcorn bag, no face visible")],
"Tavla": [
 ("tavla_a", [0, 1], f"cozy living room in the evening, {e} sits at a table with an open wooden backgammon board, confident smug grin, arms crossed, {k} sits opposite rolling two dice, calm smile, tea glasses"),
 ("tavla_b", [2], f"cozy living room in the evening, {e} slumps over a backgammon board defeated, head in his hands, {k} sits opposite with both arms raised in victory, laughing"),
 ("tavla_c", [3, 4], f"a big smartphone screen in the center, dark cozy room behind, on the screen a photo: head and shoulders of slim {e}, sulking pout, arms crossed, two small red hand drawn devil horns on his head, wide empty space below his arms at the bottom of the photo")],
"Kardan kalp": [
 ("kar_a", [0], f"snowy evening street, street lamps with falling snowflakes, everything white, side view, {ek} and {kk} walk side by side arm in arm through the snow, mid-step, turned to each other and smiling, footprints behind them, warm glowing windows"),
 ("kar_b", [1, 2], f"snowy evening under a street lamp, {ek} holds one single white heart-shaped snowball in his open cupped hands and offers it to {kk}, they look into each other's eyes, her hands are clasped together in delight, snow on the trees, warm windows"),
 ("kar_c", [3, 4], f"close-up portrait, {kk} holds one white heart-shaped snowball in her plain mittens close to her chest, plain coat without any badge, rosy cheeks, happy tender smile, snowflakes, warm street lamp")],
"Çay kenarında kahvaltı": [
 ("kahvalti_a", [0], f"early morning, misty green meadow, big leafy trees, a wide clear stream flows right in front, golden sunrise, {e} and {k} sit on a red and white checkered picnic blanket on the bank with a breakfast of golden buns, a teapot and small tea glasses, smiling at each other"),
 ("kahvalti_b", [1, 2], f"medium shot on a picnic blanket beside a stream in the morning, {k} happily holds a steaming golden pastry bun with both hands, {e} laughs and holds a small tulip-shaped glass of red tea, a teapot and a basket of buns, small birds")],
"Doğum günü pastası": [
 ("pasta_a", [0, 1], f"sunny park under big trees, {k} stands beside a wooden bench and presents a round birthday cake with candles on the bench with open arms, joyful, {e} walks in from the side, both hands on his cheeks, surprised and overjoyed"),
 ("pasta_b", [2], "close-up, a round white cream birthday cake, on top a heart shape made of small dark chocolate chips, lit candles, next to it a glass bottle of cold lemonade with water drops, on a wooden park bench, green trees behind"),
 ("pasta_c", [3], f"sunny park, {e} and {k} sit close together on a wooden bench eating cake from small plates, one bottle of lemonade between them, laughing together, sunlight through the leaves")],
"Şatonun önünde": [
 ("sato_a", [0], f"wide landscape, a fairytale white castle with pointed towers and blue roofs on green hills, trees, a lake with a small pirate ship, sunny blue sky, {e} and {k} small in the foreground holding hands"),
 ("sato_b", [1], f"{e} in the foreground seen from behind holds up a camera and photographs {k} who poses shyly, a white fairytale castle with blue roofs behind her, sunny day"),
 ("sato_c", [2], f"close-up portrait, {k} laughs happily at the viewer, wind in her hair, a white fairytale castle with blue roofs softly in the distance behind her, sunny day")],
"Hamburger": [
 ("burger_a", [0, 1], f"cozy retro burger restaurant, {e} and {k} sit opposite each other at a table, she pushes a tray with a half eaten big hamburger toward him, fries and drinks, his own plate is empty, neon lights"),
 ("burger_b", [2], f"cozy retro burger restaurant, {e} bites into a big hamburger with full cheeks, {k} rests her chin on her hand and watches him lovingly, laughing, fries on the table")],
"Kaktüs": [
 ("kaktus_a", [0], f"bright home office, {e} stands at his desk with a computer and opens a cardboard parcel, curious happy face, morning light"),
 ("kaktus_b", [1], "close-up of a small glass dome on a wooden desk in an empty home office, inside the dome a tiny green cactus in a clay pot and next to it two tiny clay figurines holding hands, the left figurine is a boy with short brown hair and a yellow shirt, the right figurine is a girl with long red hair and a light blue dress, a folded paper note leans beside the dome, warm morning light, nobody in the room"),
 ("kaktus_c", [2], f"home office in the evening, {e} sits at his computer desk, chin on his hand, looks dreamily with a smile at a small glass dome with a tiny cactus on the corner of the desk, warm desk lamp")],
"Kelebekli kolye": [
 ("kolye_a", [0], "close-up from above, an open small white jewelry gift box with white velvet, a thin silver chain necklace inside with five small dark navy blue butterfly pendants, two butterflies side by side above, three butterflies side by side below, sparkling light, dark blue evening table"),
 ("kolye_b", [1], f"evening balcony with fairy lights, {e} holds out a small open white jewelry box with a silver necklace of small navy blue butterflies inside to {k}, she covers her mouth with happy surprise, side view, looking at the box"),
 ("kolye_c", [2], f"portrait, the whole head and face visible, {k} smiles with shining happy tearful eyes, she touches her necklace with her fingertips, a thin silver chain with five small navy blue butterflies in a row around her neck, warm fairy lights behind")],
"Yüzme dersi": [
 ("yuzme_a", [0], "wide shot, sunny beach holiday, deep blue sea, golden sand, a parasol with two towels, gentle waves, palm trees and a small boat, bright summer sky"),
 ("yuzme_b", [1, 2, 3], f"open blue sea with the sandy beach and a parasol far behind, bright summer sky, {K} wearing a light sky-blue t-shirt floats inside a green and white striped swim ring, nervous but smiling, {E} wearing a golden yellow t-shirt stands chest-deep in the sea and holds the ring with both hands, encouraging smile"),
 ("yuzme_c", [4], f"wide shot of the open sea at golden hour, {K} wearing a light sky-blue t-shirt with a high round neckline swims with her head and shoulders above the water, one arm stretched forward, looks back with a proud happy smile, an empty green and white swim ring floats far behind her, sparkling water, splashes")],
}
if __name__ == '__main__':
    tohum = int(sys.argv[2]) if len(sys.argv) > 2 else 107; sec = sys.argv[3:]
    L = [{"ad": "ani_" + a, "istem": ST + t + SON, "tohum": tohum + i} for i, (a, _, t) in enumerate(p for v in PL.values() for p in v) if not sec or a in sec]
    json.dump(L, open(sys.argv[1], 'w', encoding='utf-8')); print(len(L), 'resim')
