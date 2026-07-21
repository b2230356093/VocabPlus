import json, urllib.request

try:
    with open("api_key.txt", "r") as f:
        API_KEY = [line.strip() for line in f if line.strip() and not line.startswith('#')][0]
except FileNotFoundError:
    API_KEY = 'YOUR_API_KEY_HERE'

prompt = 'For the English word "vacation" (Turkish: tatil, A2), give JSON: {"category":"Seyahat","sentence_en":"We went on a ___ to France."}'
url = f'https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash:generateContent?key={API_KEY}'
body = json.dumps({'contents':[{'parts':[{'text':prompt}]}],'generationConfig':{'temperature':0.4,'maxOutputTokens':120}}).encode()
req = urllib.request.Request(url, data=body, headers={'Content-Type':'application/json'}, method='POST')
try:
    with urllib.request.urlopen(req, timeout=30) as r:
        data = json.loads(r.read())
        print('CEVAP:', data['candidates'][0]['content']['parts'][0]['text'])
except urllib.error.HTTPError as e:
    print('HTTP', e.code, e.read().decode()[:400])
except Exception as ex:
    print('HATA:', ex)
