"""katalog.json üretir: python3 icerik/olustur.py <ses.json> <video.json>"""
import json, sys
k = dict(surum=1, ses=json.load(open(sys.argv[1])), video=json.load(open(sys.argv[2])), rehber=json.load(open('icerik/rehber.json')))
for x in k['rehber']: x['kontrol'] = '26.12.2026'
json.dump(k, open('icerik/katalog.json', 'w'), ensure_ascii=False, separators=(',', ':')); print({a: len(k[a]) for a in ('ses', 'video', 'rehber')})
