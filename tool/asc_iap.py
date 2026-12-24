"""Creates the Launch Away in-app purchases in App Store Connect with the API key.

Safe to run again: products that already exist are completed, not made twice.
Prints a GitHub annotation per product. No secrets are printed.
usage: asc_iap.py KEY_ID ISSUER P8 BUNDLE SCREENSHOT.png
"""
import hashlib, json, os, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

API = 'https://api.appstoreconnect.apple.com'
key_id, issuer, p8, bundle, shot = sys.argv[1:6]
PEM = open(p8).read().replace('\r', '')

def note(level, msg):
    print(f'::{level}::iap: {msg}', file=sys.stderr)

_tok = [None, 0]
def tok():
    if time.time() - _tok[1] > 900:
        now = int(time.time())
        _tok[0] = jwt.encode({'iss': issuer, 'iat': now, 'exp': now + 1100, 'aud': 'appstoreconnect-v1'}, PEM, algorithm='ES256', headers={'kid': key_id, 'typ': 'JWT'})
        _tok[1] = now
    return _tok[0]

class ApiError(Exception):
    pass

def call(method, path, body=None):
    url = path if path.startswith('http') else API + path
    req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                 headers={'Authorization': f'Bearer {tok()}', 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        raise ApiError(f'{method} {urllib.parse.urlparse(url).path} HTTP {e.code}: ' + e.read().decode('utf-8', 'replace').replace('\n', ' ')[:500])

def all_pages(path):
    out, url = [], path
    while url:
        d = call('GET', url)
        out += d.get('data', [])
        url = d.get('links', {}).get('next')
    return out

P = [  # productId, reference name, display name (35), description (55), price
    ('la_everything', 'Everything + No ads', 'Everything + No Ads', 'All rockets and backgrounds, and no ads.', '10.99'),
    ('la_all_items', 'All rockets + backgrounds', 'All Rockets + Backgrounds', 'Unlock every rocket style and background.', '9.99'),
    ('la_remove_ads', 'Remove ads', 'Remove Ads', 'Play with no banner or between-level ads.', '2.99'),
]
for pid, name in [('gold', 'Gold'), ('shuttle', 'Shuttle'), ('candy', 'Candy'), ('silver', 'Silver Jet'), ('firered', 'Fire Red'),
                  ('ice', 'Ice'), ('rainbow', 'Rainbow'), ('wood', 'Wooden Toy'), ('neon', 'Neon')]:
    P.append((f'la_rocket_{pid}', f'{name} rocket', f'{name} Rocket', f'Unlock the {name} rocket style.', '0.99'))
for pid, name in [('sunset', 'Sunset'), ('ocean', 'Ocean'), ('candy', 'Candy Land'), ('snow', 'Snow Hills'), ('desert', 'Desert Night'),
                  ('hills', 'Green Hills'), ('galaxy', 'Galaxy'), ('garden', 'Flower Garden'), ('moon', 'Moon')]:
    P.append((f'la_bg_{pid}', f'{name} background', f'{name} Background', f'Unlock the {name} background.', '0.99'))

apps = call('GET', '/v1/apps?' + urllib.parse.urlencode({'filter[bundleId]': bundle}))['data']
if not apps:
    note('error', 'app not found'); sys.exit(1)
app = apps[0]['id']
existing = {d['attributes']['productId']: d for d in all_pages(f'/v1/apps/{app}/inAppPurchasesV2?limit=200')}
terr = [t['id'] for t in all_pages('/v1/territories?limit=200') if t['id'] != 'CHN']
png = open(shot, 'rb').read()
fails = 0
summary = []

for pid, ref, disp, desc, price in P:
    try:
        if pid in existing:
            iap = existing[pid]['id']
        else:
            iap = call('POST', '/v2/inAppPurchases', {'data': {'type': 'inAppPurchases', 'attributes': {
                'name': ref, 'productId': pid, 'inAppPurchaseType': 'NON_CONSUMABLE', 'familySharable': False,
                'reviewNote': 'Bought in the Shop on the home screen. Unlocks the item for good. Restore Purchases is in the Shop.'},
                'relationships': {'app': {'data': {'type': 'apps', 'id': app}}}}})['data']['id']
        done = []
        locs = call('GET', f'/v2/inAppPurchases/{iap}/inAppPurchaseLocalizations')['data']
        if not any(l['attributes']['locale'] == 'en-US' for l in locs):
            call('POST', '/v1/inAppPurchaseLocalizations', {'data': {'type': 'inAppPurchaseLocalizations',
                 'attributes': {'locale': 'en-US', 'name': disp, 'description': desc},
                 'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap}}}}})
            done.append('name')
        try:
            has_price = bool(call('GET', f'/v2/inAppPurchases/{iap}/iapPriceSchedule').get('data'))
        except ApiError:
            has_price = False
        if not has_price:
            pts = all_pages(f'/v2/inAppPurchases/{iap}/pricePoints?filter[territory]=USA&limit=200')
            pt = [p for p in pts if p['attributes']['customerPrice'] == price]
            if not pt:
                raise ApiError(f'no USA price point {price}')
            call('POST', '/v1/inAppPurchasePriceSchedules', {
                'data': {'type': 'inAppPurchasePriceSchedules', 'relationships': {
                    'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap}},
                    'baseTerritory': {'data': {'type': 'territories', 'id': 'USA'}},
                    'manualPrices': {'data': [{'type': 'inAppPurchasePrices', 'id': '${p1}'}]}}},
                'included': [{'type': 'inAppPurchasePrices', 'id': '${p1}', 'attributes': {'startDate': None},
                              'relationships': {'inAppPurchasePricePoint': {'data': {'type': 'inAppPurchasePricePoints', 'id': pt[0]['id']}}}}]})
            done.append('price')
        try:
            has_av = bool(call('GET', f'/v2/inAppPurchases/{iap}/inAppPurchaseAvailability').get('data'))
        except ApiError:
            has_av = False
        if not has_av:
            call('POST', '/v1/inAppPurchaseAvailabilities', {'data': {'type': 'inAppPurchaseAvailabilities',
                 'attributes': {'availableInNewTerritories': True}, 'relationships': {
                     'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap}},
                     'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in terr]}}}})
            done.append('countries')
        try:
            has_shot = bool(call('GET', f'/v2/inAppPurchases/{iap}/appStoreReviewScreenshot').get('data'))
        except ApiError:
            has_shot = False
        if not has_shot:
            s = call('POST', '/v1/inAppPurchaseAppStoreReviewScreenshots', {'data': {'type': 'inAppPurchaseAppStoreReviewScreenshots',
                     'attributes': {'fileName': 'shop.png', 'fileSize': len(png)},
                     'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap}}}}})['data']
            for op in s['attributes']['uploadOperations']:
                chunk = png[op['offset']:op['offset'] + op['length']]
                r = urllib.request.Request(op['url'], method=op['method'], data=chunk, headers={h['name']: h['value'] for h in op['requestHeaders']})
                urllib.request.urlopen(r).read()
            call('PATCH', f'/v1/inAppPurchaseAppStoreReviewScreenshots/{s["id"]}', {'data': {'type': 'inAppPurchaseAppStoreReviewScreenshots',
                 'id': s['id'], 'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(png).hexdigest()}}})
            done.append('screenshot')
        state = call('GET', f'/v2/inAppPurchases/{iap}')['data']['attributes'].get('state')
        summary.append(f'{pid}={state}' + (f' (+{"/".join(done)})' if done else ''))
    except ApiError as e:
        fails += 1
        summary.append(f'{pid}=ERROR')
        print(f'{pid}: {e}', file=sys.stderr)
ready = sum(1 for x in summary if '=READY_TO_SUBMIT' in x)
note('notice', f'{ready} of {len(P)} ready to submit. ' + '; '.join(x for x in summary if '=READY_TO_SUBMIT' not in x))
sys.exit(1 if fails else 0)
