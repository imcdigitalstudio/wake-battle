"""Fills an app's App Store page with the App Store Connect API key.

usage: asc_store.py KEY_ID ISSUER P8 CONFIG.json [steps...]
steps (default all): info age version review shots price avail rights subs iap build status

Safe to run again: each step checks what is already there.
Prints GitHub annotations. No secrets are printed.
"""
import hashlib, json, os, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

API = 'https://api.appstoreconnect.apple.com'
key_id, issuer, p8, cfg_path = [x.strip() for x in sys.argv[1:5]]
steps = sys.argv[5:] or ['info', 'age', 'version', 'review', 'shots', 'price', 'avail', 'rights', 'subs', 'iap', 'build', 'status']
PEM = open(p8).read().replace('\r', '')
C = json.load(open(cfg_path))
BASE = os.path.dirname(os.path.abspath(cfg_path))


def note(level, msg):
    print(f'::{level}::{msg}', file=sys.stderr, flush=True)


_tok = [None, 0]


def tok():
    if time.time() - _tok[1] > 900:
        now = int(time.time())
        _tok[0] = jwt.encode({'iss': issuer, 'iat': now, 'exp': now + 1100, 'aud': 'appstoreconnect-v1'}, PEM,
                             algorithm='ES256', headers={'kid': key_id, 'typ': 'JWT'})
        _tok[1] = now
    return _tok[0]


class ApiError(Exception):
    pass


def call(method, path, body=None, tries=3):
    url = path if path.startswith('http') else API + path
    for i in range(tries):
        req = urllib.request.Request(url, method=method, data=json.dumps(body).encode() if body is not None else None,
                                     headers={'Authorization': f'Bearer {tok()}', 'Content-Type': 'application/json'})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                raw = r.read()
                return json.loads(raw) if raw else {}
        except urllib.error.HTTPError as e:
            txt = e.read().decode('utf-8', 'replace').replace('\n', ' ')
            if e.code in (429, 500, 502, 503) and i < tries - 1:
                time.sleep(5 * (i + 1))
                continue
            raise ApiError(f'{method} {urllib.parse.urlparse(url).path} HTTP {e.code}: {txt[:900]}')
        except urllib.error.URLError as e:
            if i < tries - 1:
                time.sleep(5)
                continue
            raise ApiError(f'{method} {url}: {e}')


def get(path):
    return call('GET', path)


def all_pages(path):
    out, url = [], path
    while url:
        d = call('GET', url)
        out += d.get('data', [])
        url = d.get('links', {}).get('next')
    return out


def upload_ops(ops, data):
    for op in ops:
        chunk = data[op['offset']:op['offset'] + op['length']]
        r = urllib.request.Request(op['url'], method=op['method'], data=chunk,
                                   headers={h['name']: h['value'] for h in op['requestHeaders']})
        urllib.request.urlopen(r, timeout=120).read()


app = all_pages('/v1/apps?' + urllib.parse.urlencode({'filter[bundleId]': C['bundle']}))
app = [a for a in app if a['attributes']['bundleId'] == C['bundle']]
if not app:
    note('error', f'app {C["bundle"]} not found in App Store Connect')
    sys.exit(1)
APP = app[0]['id']


def edit_info():
    infos = all_pages(f'/v1/apps/{APP}/appInfos')
    info = [i for i in infos if i['attributes'].get('appStoreState') not in ('READY_FOR_SALE', 'READY_FOR_DISTRIBUTION')] or infos
    return info[0]['id']


def territories():
    return [t['id'] for t in all_pages('/v1/territories?limit=200') if t['id'] not in C.get('skip_territories', ['CHN'])]


def version():
    vs = all_pages(f'/v1/apps/{APP}/appStoreVersions?filter[platform]=IOS&limit=50')
    vs = [v for v in vs if v['attributes']['appStoreState'] in ('PREPARE_FOR_SUBMISSION', 'DEVELOPER_REJECTED', 'REJECTED', 'METADATA_REJECTED')]
    if not vs:
        raise ApiError('no editable iOS version')
    return vs[0]['id']


def s_info():
    info = edit_info()
    rel = {'primaryCategory': {'data': {'type': 'appCategories', 'id': C['category']}}}
    if C.get('category2'):
        rel['secondaryCategory'] = {'data': {'type': 'appCategories', 'id': C['category2']}}
    for k, key in (('sub1', 'primarySubcategoryOne'), ('sub2', 'primarySubcategoryTwo')):
        if C.get(k):
            rel[key] = {'data': {'type': 'appCategories', 'id': C[k]}}
    call('PATCH', f'/v1/appInfos/{info}', {'data': {'type': 'appInfos', 'id': info, 'relationships': rel}})
    locs = all_pages(f'/v1/appInfos/{info}/appInfoLocalizations')
    loc = [l for l in locs if l['attributes']['locale'] == 'en-US'][0]
    call('PATCH', f'/v1/appInfoLocalizations/{loc["id"]}', {'data': {'type': 'appInfoLocalizations', 'id': loc['id'], 'attributes': {
        'name': C['name'], 'subtitle': C['subtitle'], 'privacyPolicyUrl': C['privacy_url']}}})
    return 'name, subtitle, privacy link, category'


def s_age():
    info = edit_info()
    decl = get(f'/v1/appInfos/{info}/ageRatingDeclaration')['data']
    cur = decl['attributes']
    want = {}
    skip = {'ageRatingOverride', 'ageRatingOverrideV2', 'koreaAgeRatingOverride', 'developerAgeRatingInfoUrl', 'kidsAgeBand',
            'seventeenPlus', 'gracRatingClassificationNumber'}
    levels = {'alcoholTobaccoOrDrugUseOrReferences', 'contests', 'gamblingSimulated', 'gunsOrOtherWeapons', 'medicalOrTreatmentInformation',
              'profanityOrCrudeHumor', 'sexualContentGraphicAndNudity', 'sexualContentOrNudity', 'horrorOrFearThemes',
              'matureOrSuggestiveThemes', 'violenceCartoonOrFantasy', 'violenceRealisticProlongedGraphicOrSadistic', 'violenceRealistic'}
    for k, v in cur.items():
        if k in skip:
            continue
        want[k] = 'NONE' if k in levels else False
    for k, v in C.get('age', {}).items():
        want[k] = v
    import re
    for _ in range(25):
        try:
            call('PATCH', f'/v1/ageRatingDeclarations/{decl["id"]}', {'data': {'type': 'ageRatingDeclarations', 'id': decl['id'], 'attributes': want}})
            break
        except ApiError as e:
            m = re.findall(r"attribute '(\w+)'\. Expected a (\w+)", str(e))
            if not m:
                print('age attributes were: ' + json.dumps(cur), file=sys.stderr)
                raise
            for k, typ in m:
                want[k] = False if typ == 'BOOLEAN' else 'NONE'
            for k, v in C.get('age', {}).items():
                want[k] = v
    return 'age answers: none of the mature topics'


def s_version():
    v = version()
    call('PATCH', f'/v1/appStoreVersions/{v}', {'data': {'type': 'appStoreVersions', 'id': v, 'attributes': {
        'copyright': C['copyright'], 'releaseType': 'MANUAL'}}})
    locs = all_pages(f'/v1/appStoreVersions/{v}/appStoreVersionLocalizations')
    loc = [l for l in locs if l['attributes']['locale'] == 'en-US'][0]
    desc = open(os.path.join(BASE, C['description_file'])).read().strip()
    call('PATCH', f'/v1/appStoreVersionLocalizations/{loc["id"]}', {'data': {'type': 'appStoreVersionLocalizations', 'id': loc['id'], 'attributes': {
        'description': desc, 'keywords': C['keywords'], 'promotionalText': C['promo'], 'supportUrl': C['support_url']}}})
    return 'description, keywords, promo text, support link, copyright, manual release'


def s_review():
    v = version()
    r = C['review']
    attrs = {'demoAccountRequired': False, 'notes': open(os.path.join(BASE, r['notes_file'])).read().strip()}
    # The review contact is copied from another app of the same account, so it never sits in this public repo.
    src = [a for a in all_pages('/v1/apps?' + urllib.parse.urlencode({'filter[bundleId]': r['copy_contact_from']}))
           if a['attributes']['bundleId'] == r['copy_contact_from']]
    for sv in all_pages(f'/v1/apps/{src[0]["id"]}/appStoreVersions?filter[platform]=IOS&limit=10'):
        try:
            d0 = get(f'/v1/appStoreVersions/{sv["id"]}/appStoreReviewDetail').get('data')
        except ApiError:
            d0 = None
        if d0 and d0['attributes'].get('contactPhone'):
            for k in ('contactFirstName', 'contactLastName', 'contactPhone', 'contactEmail'):
                attrs[k] = d0['attributes'][k]
            break
    if 'contactPhone' not in attrs:
        raise ApiError('no review contact found to copy')
    try:
        d = get(f'/v1/appStoreVersions/{v}/appStoreReviewDetail').get('data')
    except ApiError:
        d = None
    if d:
        call('PATCH', f'/v1/appStoreReviewDetails/{d["id"]}', {'data': {'type': 'appStoreReviewDetails', 'id': d['id'], 'attributes': attrs}})
    else:
        call('POST', '/v1/appStoreReviewDetails', {'data': {'type': 'appStoreReviewDetails', 'attributes': attrs,
                                                            'relationships': {'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': v}}}}})
    return 'review contact and notes'


def s_shots():
    v = version()
    locs = all_pages(f'/v1/appStoreVersions/{v}/appStoreVersionLocalizations')
    loc = [l for l in locs if l['attributes']['locale'] == 'en-US'][0]['id']
    sets = {s['attributes']['screenshotDisplayType']: s['id'] for s in all_pages(f'/v1/appStoreVersionLocalizations/{loc}/appScreenshotSets')}
    out = []
    for kind, folder in C['screenshots'].items():
        files = sorted(f for f in os.listdir(os.path.join(BASE, folder)) if f.endswith('.png'))[:10]
        sid = sets.get(kind)
        if not sid:
            sid = call('POST', '/v1/appScreenshotSets', {'data': {'type': 'appScreenshotSets', 'attributes': {'screenshotDisplayType': kind},
                                                                  'relationships': {'appStoreVersionLocalization': {'data': {'type': 'appStoreVersionLocalizations', 'id': loc}}}}})['data']['id']
        have = all_pages(f'/v1/appScreenshotSets/{sid}/appScreenshots')
        good = [h for h in have if (h['attributes'].get('assetDeliveryState') or {}).get('state') in ('COMPLETE', 'UPLOAD_COMPLETE')]
        if len(good) >= len(files):
            out.append(f'{kind}: {len(good)} already')
            continue
        for h in have:
            call('DELETE', f'/v1/appScreenshots/{h["id"]}')
        for f in files:
            data = open(os.path.join(BASE, folder, f), 'rb').read()
            s = call('POST', '/v1/appScreenshots', {'data': {'type': 'appScreenshots', 'attributes': {'fileName': f, 'fileSize': len(data)},
                                                             'relationships': {'appScreenshotSet': {'data': {'type': 'appScreenshotSets', 'id': sid}}}}})['data']
            upload_ops(s['attributes']['uploadOperations'], data)
            call('PATCH', f'/v1/appScreenshots/{s["id"]}', {'data': {'type': 'appScreenshots', 'id': s['id'],
                                                                     'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(data).hexdigest()}}})
        time.sleep(20)
        have = all_pages(f'/v1/appScreenshotSets/{sid}/appScreenshots')
        states = [(h['attributes'].get('assetDeliveryState') or {}) for h in have]
        bad = [s for s in states if s.get('state') == 'FAILED']
        if bad:
            note('warning', f'{kind}: {len(bad)} screenshots failed: ' + json.dumps(bad[0].get('errors'))[:400])
        out.append(f'{kind}: {len(have) - len(bad)} of {len(files)} sent')
    return '; '.join(out)


def s_price():
    try:
        if get(f'/v1/apps/{APP}/appPriceSchedule').get('data'):
            sched = get(f'/v1/apps/{APP}/appPriceSchedule/manualPrices').get('data')
            if sched:
                return 'price already set'
    except ApiError:
        pass
    pts = all_pages(f'/v1/apps/{APP}/appPricePoints?filter[territory]=USA&limit=200')
    free = [p for p in pts if float(p['attributes']['customerPrice']) == 0.0][0]
    call('POST', '/v1/appPriceSchedules', {'data': {'type': 'appPriceSchedules', 'relationships': {
        'app': {'data': {'type': 'apps', 'id': APP}}, 'baseTerritory': {'data': {'type': 'territories', 'id': 'USA'}},
        'manualPrices': {'data': [{'type': 'appPrices', 'id': '${p1}'}]}}},
        'included': [{'type': 'appPrices', 'id': '${p1}', 'attributes': {'startDate': None},
                      'relationships': {'appPricePoint': {'data': {'type': 'appPricePoints', 'id': free['id']}}}}]})
    return 'price Free'


def s_avail():
    try:
        if get(f'/v1/apps/{APP}/appAvailabilityV2').get('data'):
            return 'countries already set'
    except ApiError:
        pass
    skip = set(C.get('skip_territories', ['CHN']))
    terr = [t['id'] for t in all_pages('/v1/territories?limit=200')]
    inc = [{'type': 'territoryAvailabilities', 'id': f'${{t{i}}}', 'attributes': {'available': t not in skip},
            'relationships': {'territory': {'data': {'type': 'territories', 'id': t}}}} for i, t in enumerate(terr)]
    def post(extra):
        call('POST', '/v2/appAvailabilities', {'data': {'type': 'appAvailabilities', 'attributes': {'availableInNewTerritories': True},
                                                        'relationships': {'app': {'data': {'type': 'apps', 'id': APP}},
                                                                          'territoryAvailabilities': {'data': [{'type': 'territoryAvailabilities', 'id': x['id']} for x in inc if x['type'] == 'territoryAvailabilities']}}},
                                               'included': inc + extra})
    try:
        post([])
    except ApiError as e:
        if "type 'territories'" not in str(e):
            raise
        post([{'type': 'territories', 'id': t} for t in terr])
    return f'{len(terr) - len(skip)} countries (no China mainland)'


def s_rights():
    call('PATCH', f'/v1/apps/{APP}', {'data': {'type': 'apps', 'id': APP, 'attributes': {'contentRightsDeclaration': 'DOES_NOT_USE_THIRD_PARTY_CONTENT'}}})
    return 'content rights: no third-party content'


def review_shot(kind, owner_type, owner_id, png):
    path = {'subscriptions': f'/v1/subscriptions/{owner_id}/appStoreReviewScreenshot',
            'inAppPurchases': f'/v2/inAppPurchases/{owner_id}/appStoreReviewScreenshot'}[owner_type]
    try:
        if get(path).get('data'):
            return False
    except ApiError:
        pass
    rel = {'subscriptions': 'subscription', 'inAppPurchases': 'inAppPurchaseV2'}[owner_type]
    s = call('POST', f'/v1/{kind}', {'data': {'type': kind, 'attributes': {'fileName': 'review.png', 'fileSize': len(png)},
                                              'relationships': {rel: {'data': {'type': owner_type, 'id': owner_id}}}}})['data']
    upload_ops(s['attributes']['uploadOperations'], png)
    call('PATCH', f'/v1/{kind}/{s["id"]}', {'data': {'type': kind, 'id': s['id'], 'attributes': {'uploaded': True, 'sourceFileChecksum': hashlib.md5(png).hexdigest()}}})
    return True


def s_subs():
    S = C.get('subscriptions')
    if not S:
        return None
    png = open(os.path.join(BASE, S['review_screenshot']), 'rb').read()
    groups = all_pages(f'/v1/apps/{APP}/subscriptionGroups')
    g = [x for x in groups if x['attributes']['referenceName'] == S['group']]
    if g:
        gid = g[0]['id']
    else:
        gid = call('POST', '/v1/subscriptionGroups', {'data': {'type': 'subscriptionGroups', 'attributes': {'referenceName': S['group']},
                                                               'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}}})['data']['id']
    glocs = all_pages(f'/v1/subscriptionGroups/{gid}/subscriptionGroupLocalizations')
    if not any(l['attributes']['locale'] == 'en-US' for l in glocs):
        call('POST', '/v1/subscriptionGroupLocalizations', {'data': {'type': 'subscriptionGroupLocalizations',
                                                                     'attributes': {'locale': 'en-US', 'name': S['group_display'], 'customAppName': None},
                                                                     'relationships': {'subscriptionGroup': {'data': {'type': 'subscriptionGroups', 'id': gid}}}}})
    have = {x['attributes']['productId']: x for x in all_pages(f'/v1/subscriptionGroups/{gid}/subscriptions')}
    terr = territories()
    out = []
    for level, p in enumerate(S['items'], start=1):
        done = []
        if p['id'] in have:
            sid = have[p['id']]['id']
        else:
            sid = call('POST', '/v1/subscriptions', {'data': {'type': 'subscriptions', 'attributes': {
                'name': p['ref'], 'productId': p['id'], 'subscriptionPeriod': p['period'], 'familySharable': False,
                'reviewNote': S['review_note'], 'groupLevel': level},
                'relationships': {'group': {'data': {'type': 'subscriptionGroups', 'id': gid}}}}})['data']['id']
            done.append('made')
        locs = all_pages(f'/v1/subscriptions/{sid}/subscriptionLocalizations')
        if not any(l['attributes']['locale'] == 'en-US' for l in locs):
            call('POST', '/v1/subscriptionLocalizations', {'data': {'type': 'subscriptionLocalizations',
                                                                    'attributes': {'locale': 'en-US', 'name': p['name'], 'description': p['desc']},
                                                                    'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': sid}}}}})
            done.append('name')
        try:
            av = get(f'/v1/subscriptions/{sid}/subscriptionAvailability').get('data')
        except ApiError:
            av = None
        if not av:
            call('POST', '/v1/subscriptionAvailabilities', {'data': {'type': 'subscriptionAvailabilities', 'attributes': {'availableInNewTerritories': True},
                                                                     'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': sid}},
                                                                                       'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in terr]}}}})
            done.append('countries')
        prices = all_pages(f'/v1/subscriptions/{sid}/prices?limit=200&include=territory')
        priced = set()
        for x in prices:
            t = x.get('relationships', {}).get('territory', {}).get('data')
            if t:
                priced.add(t['id'])
        if 'USA' not in priced or len(priced) < len(terr) + 1:
            pts = all_pages(f'/v1/subscriptions/{sid}/pricePoints?filter[territory]=USA&limit=200')
            pt = [x for x in pts if x['attributes']['customerPrice'] == p['price']]
            if not pt:
                raise ApiError(f'no USA price {p["price"]}')
            eq = [pt[0]] + all_pages(f'/v1/subscriptionPricePoints/{pt[0]["id"]}/equalizations?limit=200&include=territory')
            n = 0
            for e in eq:
                t = e.get('relationships', {}).get('territory', {}).get('data', {}).get('id') or ('USA' if e is pt[0] else None)
                if not t or t in priced:
                    continue
                try:
                    call('POST', '/v1/subscriptionPrices', {'data': {'type': 'subscriptionPrices', 'attributes': {'startDate': None, 'preserveCurrentPrice': False},
                                                                     'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': sid}},
                                                                                       'subscriptionPricePoint': {'data': {'type': 'subscriptionPricePoints', 'id': e['id']}},
                                                                                       'territory': {'data': {'type': 'territories', 'id': t}}}}})
                    n += 1
                except ApiError as er:
                    if n == 0 and t == 'USA':
                        raise
                    print(f'price {t}: {er}', file=sys.stderr)
            done.append(f'{n} prices')
        if p.get('trial'):
            offers = all_pages(f'/v1/subscriptions/{sid}/introductoryOffers?limit=200&include=territory')
            got = set()
            for o in offers:
                t = o.get('relationships', {}).get('territory', {}).get('data')
                if t:
                    got.add(t['id'])
            n = 0
            for t in terr:
                if t in got:
                    continue
                try:
                    call('POST', '/v1/subscriptionIntroductoryOffers', {'data': {'type': 'subscriptionIntroductoryOffers', 'attributes': {
                        'duration': p['trial'], 'offerMode': 'FREE_TRIAL', 'numberOfPeriods': 1, 'startDate': None, 'endDate': None},
                        'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': sid}},
                                          'territory': {'data': {'type': 'territories', 'id': t}}}}})
                    n += 1
                except ApiError as er:
                    print(f'trial {t}: {er}', file=sys.stderr)
                    if n == 0:
                        raise
            if n:
                done.append(f'trial in {n} countries')
        if review_shot('subscriptionAppStoreReviewScreenshots', 'subscriptions', sid, png):
            done.append('screenshot')
        state = get(f'/v1/subscriptions/{sid}')['data']['attributes'].get('state')
        print(f'{p["id"]} priced territories: {len(priced)}', file=sys.stderr)
        if state == 'MISSING_METADATA':
            try:
                rs = get(f'/v1/subscriptions/{sid}/appStoreReviewScreenshot').get('data') or {}
                print(f'{p["id"]} review shot: ' + json.dumps((rs.get('attributes') or {}).get('assetDeliveryState')), file=sys.stderr)
            except ApiError as er:
                print(f'{p["id"]} review shot: {er}', file=sys.stderr)
            for l in all_pages(f'/v1/subscriptions/{sid}/subscriptionLocalizations'):
                print(f'{p["id"]} loc: {l["attributes"]}', file=sys.stderr)
            for l in all_pages(f'/v1/subscriptionGroups/{gid}/subscriptionGroupLocalizations'):
                print(f'group loc: {l["attributes"]}', file=sys.stderr)
            print(f'{p["id"]} attrs: ' + json.dumps(get(f'/v1/subscriptions/{sid}')['data']['attributes']), file=sys.stderr)
        out.append(f'{p["id"]}={state}' + (f' (+{"/".join(done)})' if done else ''))
    return '; '.join(out)


def s_iap():
    I = C.get('iaps')
    if not I:
        return None
    png = open(os.path.join(BASE, I['review_screenshot']), 'rb').read()
    existing = {d['attributes']['productId']: d for d in all_pages(f'/v1/apps/{APP}/inAppPurchasesV2?limit=200')}
    terr = territories()
    out, fails = [], 0
    for pid, ref, disp, desc, price in I['items']:
        try:
            if pid in existing:
                iap = existing[pid]['id']
            else:
                iap = call('POST', '/v2/inAppPurchases', {'data': {'type': 'inAppPurchases', 'attributes': {
                    'name': ref, 'productId': pid, 'inAppPurchaseType': 'NON_CONSUMABLE', 'familySharable': False, 'reviewNote': I['review_note']},
                    'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}}})['data']['id']
            locs = get(f'/v2/inAppPurchases/{iap}/inAppPurchaseLocalizations')['data']
            if not any(l['attributes']['locale'] == 'en-US' for l in locs):
                call('POST', '/v1/inAppPurchaseLocalizations', {'data': {'type': 'inAppPurchaseLocalizations',
                                                                         'attributes': {'locale': 'en-US', 'name': disp, 'description': desc},
                                                                         'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': iap}}}}})
            try:
                has_price = bool(get(f'/v2/inAppPurchases/{iap}/iapPriceSchedule').get('data'))
            except ApiError:
                has_price = False
            if not has_price:
                pts = all_pages(f'/v2/inAppPurchases/{iap}/pricePoints?filter[territory]=USA&limit=200')
                pt = [x for x in pts if x['attributes']['customerPrice'] == price]
                call('POST', '/v1/inAppPurchasePriceSchedules', {'data': {'type': 'inAppPurchasePriceSchedules', 'relationships': {
                    'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap}}, 'baseTerritory': {'data': {'type': 'territories', 'id': 'USA'}},
                    'manualPrices': {'data': [{'type': 'inAppPurchasePrices', 'id': '${p1}'}]}}},
                    'included': [{'type': 'inAppPurchasePrices', 'id': '${p1}', 'attributes': {'startDate': None},
                                  'relationships': {'inAppPurchasePricePoint': {'data': {'type': 'inAppPurchasePricePoints', 'id': pt[0]['id']}}}}]})
            try:
                has_av = bool(get(f'/v2/inAppPurchases/{iap}/inAppPurchaseAvailability').get('data'))
            except ApiError:
                has_av = False
            if not has_av:
                call('POST', '/v1/inAppPurchaseAvailabilities', {'data': {'type': 'inAppPurchaseAvailabilities', 'attributes': {'availableInNewTerritories': True},
                                                                          'relationships': {'inAppPurchase': {'data': {'type': 'inAppPurchases', 'id': iap}},
                                                                                            'availableTerritories': {'data': [{'type': 'territories', 'id': t} for t in terr]}}}})
            review_shot('inAppPurchaseAppStoreReviewScreenshots', 'inAppPurchases', iap, png)
            out.append(f'{pid}={get(f"/v2/inAppPurchases/{iap}")["data"]["attributes"].get("state")}')
        except ApiError as e:
            fails += 1
            out.append(f'{pid}=ERROR')
            print(f'{pid}: {e}', file=sys.stderr)
    ready = sum(1 for x in out if x.endswith('READY_TO_SUBMIT'))
    print('; '.join(out), file=sys.stderr)
    if fails:
        raise ApiError(f'{fails} items failed; ' + '; '.join(out))
    return f'{ready} of {len(out)} shop items ready: ' + ', '.join(sorted(set(x.split('=')[1] for x in out)))


def s_build():
    v = version()
    try:
        cur = get(f'/v1/appStoreVersions/{v}/build').get('data')
    except ApiError:
        cur = None
    builds = all_pages(f'/v1/builds?filter[app]={APP}&sort=-uploadedDate&limit=20')
    ok = [b for b in builds if b['attributes'].get('processingState') == 'VALID' and not b['attributes'].get('expired')]
    if not ok:
        return 'no processed build yet' + (f' (newest is {builds[0]["attributes"].get("processingState")})' if builds else '')
    b = ok[0]
    if b['attributes'].get('usesNonExemptEncryption') is None:
        try:
            call('PATCH', f'/v1/builds/{b["id"]}', {'data': {'type': 'builds', 'id': b['id'], 'attributes': {'usesNonExemptEncryption': False}}})
        except ApiError as e:
            print(f'encryption: {e}', file=sys.stderr)
    if cur and cur['id'] == b['id']:
        return f'build {b["attributes"]["version"]} already linked'
    call('PATCH', f'/v1/appStoreVersions/{v}/relationships/build', {'data': {'type': 'builds', 'id': b['id']}})
    return f'build {b["attributes"]["version"]} linked'


def s_submit():
    """Send the editable version to App Review, only after its build and Marketing URL are in place."""
    v = version()
    va = get(f'/v1/appStoreVersions/{v}')['data']['attributes']
    b = get(f'/v1/appStoreVersions/{v}/build').get('data')
    if not b:
        raise ApiError(f'version {va.get("versionString")} has no build yet')
    locs = all_pages(f'/v1/appStoreVersions/{v}/appStoreVersionLocalizations')
    loc = [l for l in locs if l['attributes']['locale'] == 'en-US'][0]['attributes']
    want = C.get('marketing_url')
    if want and (loc.get('marketingUrl') or '').rstrip('/') != want.rstrip('/'):
        raise ApiError(f'marketing URL is {loc.get("marketingUrl")!r}, expected {want!r}; not submitting')
    open_subs = [s for s in all_pages(f'/v1/reviewSubmissions?filter[app]={APP}&filter[platform]=IOS&limit=50')
                 if s['attributes'].get('state') in ('READY_FOR_REVIEW', 'WAITING_FOR_REVIEW', 'IN_REVIEW', 'UNRESOLVED_ISSUES')]
    if any(s['attributes']['state'] != 'READY_FOR_REVIEW' for s in open_subs):
        return 'a review submission is already with Apple: ' + ', '.join(s['attributes']['state'] for s in open_subs)
    sub = open_subs[0] if open_subs else call('POST', '/v1/reviewSubmissions', {'data': {'type': 'reviewSubmissions',
          'attributes': {'platform': 'IOS'}, 'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}}})['data']
    items = all_pages(f'/v1/reviewSubmissions/{sub["id"]}/items')
    if not items:
        call('POST', '/v1/reviewSubmissionItems', {'data': {'type': 'reviewSubmissionItems',
             'relationships': {'reviewSubmission': {'data': {'type': 'reviewSubmissions', 'id': sub['id']}},
                               'appStoreVersion': {'data': {'type': 'appStoreVersions', 'id': v}}}}})
    call('PATCH', f'/v1/reviewSubmissions/{sub["id"]}', {'data': {'type': 'reviewSubmissions', 'id': sub['id'],
         'attributes': {'submitted': True}}})
    return f'version {va.get("versionString")} sent to App Review (release: {va.get("releaseType")}, marketing URL {loc.get("marketingUrl")})'


def s_status():
    v = version()
    va = get(f'/v1/appStoreVersions/{v}')['data']['attributes']
    return f'version {va.get("versionString")} state {va.get("appStoreState")}'


def s_addsubs():
    out = []
    for g in all_pages(f'/v1/apps/{APP}/subscriptionGroups'):
        for x in all_pages(f'/v1/subscriptionGroups/{g["id"]}/subscriptions'):
            try:
                call('POST', '/v1/subscriptionSubmissions', {'data': {'type': 'subscriptionSubmissions',
                     'relationships': {'subscription': {'data': {'type': 'subscriptions', 'id': x['id']}}}}})
                out.append(f'{x["attributes"]["productId"]} added')
            except ApiError as e:
                out.append(f'{x["attributes"]["productId"]}: {str(e)[:300]}')
    return '; '.join(out) or 'no subscriptions'


def s_addiaps():
    out = []
    for x in all_pages(f'/v1/apps/{APP}/inAppPurchasesV2?limit=200'):
        try:
            call('POST', '/v1/inAppPurchaseSubmissions', {'data': {'type': 'inAppPurchaseSubmissions',
                 'relationships': {'inAppPurchaseV2': {'data': {'type': 'inAppPurchases', 'id': x['id']}}}}})
            out.append('ok')
        except ApiError as e:
            out.append(f'{x["attributes"]["productId"]}: {str(e)[:200]}')
    return f'{out.count("ok")} of {len(out)} shop items added for review; ' + '; '.join(o for o in out if o != 'ok')


def s_testflight():
    """Internal TestFlight group with the account holder, so they can install the build on their own iPhone."""
    groups = all_pages(f'/v1/apps/{APP}/betaGroups?limit=50')
    g = next((x for x in groups if x['attributes'].get('isInternalGroup')), None)
    if not g:
        g = call('POST', '/v1/betaGroups', {'data': {'type': 'betaGroups', 'attributes': {
            'name': 'Owner', 'isInternalGroup': True, 'hasAccessToAllBuilds': True},
            'relationships': {'app': {'data': {'type': 'apps', 'id': APP}}}}})['data']
    users = all_pages('/v1/users?limit=50')
    owner = next((u for u in users if 'ACCOUNT_HOLDER' in (u['attributes'].get('roles') or [])), None)
    if not owner:
        raise ApiError('no account holder found')
    a = owner['attributes']
    testers = all_pages('/v1/betaTesters?' + urllib.parse.urlencode({'filter[email]': a['username'], 'limit': 5}))
    if testers:
        try:
            call('POST', f'/v1/betaGroups/{g["id"]}/relationships/betaTesters',
                 {'data': [{'type': 'betaTesters', 'id': testers[0]['id']}]})
        except ApiError as e:
            if '409' not in str(e):
                raise
    else:
        call('POST', '/v1/betaTesters', {'data': {'type': 'betaTesters', 'attributes': {
            'email': a['username'], 'firstName': a.get('firstName') or 'Owner', 'lastName': a.get('lastName') or 'Owner'},
            'relationships': {'betaGroups': {'data': [{'type': 'betaGroups', 'id': g['id']}]}}}})
    return f'internal TestFlight group ready with the account holder (all builds: {g["attributes"].get("hasAccessToAllBuilds")})'


def s_tfstatus():
    out = []
    for g in all_pages(f'/v1/apps/{APP}/betaGroups?limit=50'):
        ts = all_pages(f'/v1/betaGroups/{g["id"]}/betaTesters?limit=50')
        out.append(f'group internal={g["attributes"].get("isInternalGroup")} testers={len(ts)} states=' +
                   ','.join(str(t['attributes'].get('state')) + '/' + str(t['attributes'].get('inviteType')) for t in ts))
    for b in all_pages(f'/v1/builds?filter[app]={APP}&limit=5'):
        d = get(f'/v1/builds/{b["id"]}/buildBetaDetail')['data']['attributes']
        out.append(f'build {b["attributes"]["version"]} processing={b["attributes"].get("processingState")} '
                   f'expired={b["attributes"].get("expired")} internal={d.get("internalBuildState")} encryption={b["attributes"].get("usesNonExemptEncryption")}')
    return ' | '.join(out)


fns = {'addsubs': s_addsubs, 'addiaps': s_addiaps, 'info': s_info, 'age': s_age, 'version': s_version, 'review': s_review, 'shots': s_shots, 'price': s_price, 'avail': s_avail,
       'rights': s_rights, 'subs': s_subs, 'iap': s_iap, 'build': s_build, 'submit': s_submit, 'status': s_status, 'testflight': s_testflight, 'tfstatus': s_tfstatus}
fails = 0
for s in steps:
    try:
        r = fns[s]()
        if r:
            note('notice', f'{s}: {r}')
    except Exception as e:
        fails += 1
        note('error', f'{s}: {str(e)[:900]}')
sys.exit(1 if fails else 0)
