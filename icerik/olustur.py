"""katalog.json üretir: python3 icerik/olustur.py <ses.json> <video.json> <uzun.json>
Uzun videolar deponun `medya` dalında durur; ayrı anahtarda tutulur ki 1.0.11 ve öncesi sürümler etkilenmesin."""
import json, sys
o = lambda y: json.load(open(y))
UZUN = 'https://raw.githubusercontent.com/hknkaradogan-cpu/bebegim-ve-biz/medya/uzun/'
k = dict(surum=2, ses=o(sys.argv[1]), video=o(sys.argv[2]), uzun=[dict(x, url=f"{UZUN}{x['id']}.mp4") for x in sorted(o(sys.argv[3]), key=lambda x: x.get('dongu', False))], rehber=o('icerik/rehber.json'))
for x in k['rehber']: x['kontrol'] = '26.12.2026'
for y in ('icerik/katalog.json', 'app/assets/icerik/katalog.json'): json.dump(k, open(y, 'w'), ensure_ascii=False, separators=(',', ':'))
print({a: len(k[a]) for a in ('ses', 'video', 'uzun', 'rehber')})
