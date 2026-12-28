"""Registers the app's bundle ID with Apple, so the app can be made in App Store Connect.

usage: asc_bundle.py KEY_ID ISSUER P8 BUNDLE NAME
Safe to run again. No secrets are printed.
"""
import json, sys, time, urllib.error, urllib.parse, urllib.request
import jwt

key_id, issuer, p8, bundle, name = [x.strip() for x in sys.argv[1:6]]
pem = open(p8).read().replace('\r', '')
now = int(time.time())
tok = jwt.encode({'iss': issuer, 'iat': now, 'exp': now + 1100, 'aud': 'appstoreconnect-v1'}, pem, algorithm='ES256',
                 headers={'kid': key_id, 'typ': 'JWT'})


def call(method, path, body=None):
    req = urllib.request.Request('https://api.appstoreconnect.apple.com/v1' + path, method=method,
                                 data=json.dumps(body).encode() if body else None,
                                 headers={'Authorization': f'Bearer {tok}', 'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=60) as r:
            return json.loads(r.read() or b'{}')
    except urllib.error.HTTPError as e:
        print(f'::error::bundle: HTTP {e.code}: {e.read().decode("utf-8", "replace")[:600]}', file=sys.stderr)
        sys.exit(1)


found = [b for b in call('GET', '/bundleIds?' + urllib.parse.urlencode({'filter[identifier]': bundle}))['data']
         if b['attributes']['identifier'] == bundle]
if found:
    print(f'::notice::bundle: {bundle} already registered', file=sys.stderr)
else:
    call('POST', '/bundleIds', {'data': {'type': 'bundleIds', 'attributes': {'identifier': bundle, 'name': name, 'platform': 'IOS'}}})
    print(f'::notice::bundle: {bundle} registered', file=sys.stderr)
