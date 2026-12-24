"""Prints the Apple Team ID for the Launch Away bundle ID, using the App Store Connect API key.

Errors are printed as GitHub annotations (no secrets in them), so they can be read without the log.
"""
import json, sys, time, urllib.error, urllib.parse, urllib.request


def fail(msg):
    print(f'::error::asc_team: {msg}', file=sys.stderr)
    sys.exit(1)


try:
    import jwt  # pyjwt
except Exception as e:
    fail(f'pyjwt not installed: {e}')

key_id, issuer, key_path, bundle = (a.strip() for a in sys.argv[1:5])
pem = open(key_path).read().replace('\r', '').strip() + '\n'
if 'BEGIN PRIVATE KEY' not in pem or 'END PRIVATE KEY' not in pem:
    fail('ASC_KEY_P8 does not look like the .p8 file text (BEGIN/END lines missing)')
print(f'::notice::asc_team: key id length {len(key_id)}, issuer length {len(issuer)}, key lines {pem.count(chr(10))}', file=sys.stderr)
try:
    token = jwt.encode({'iss': issuer, 'iat': int(time.time()), 'exp': int(time.time()) + 600, 'aud': 'appstoreconnect-v1'},
                       pem, algorithm='ES256', headers={'kid': key_id, 'typ': 'JWT'})
except Exception as e:
    fail(f'could not read the key file: {type(e).__name__}: {e}')
url = 'https://api.appstoreconnect.apple.com/v1/bundleIds?' + urllib.parse.urlencode({'filter[identifier]': bundle})
try:
    data = json.load(urllib.request.urlopen(urllib.request.Request(url, headers={'Authorization': f'Bearer {token}'})))['data']
except urllib.error.HTTPError as e:
    body = e.read().decode('utf-8', 'replace').replace('\n', ' ')[:600]
    fail(f'Apple said HTTP {e.code}: {body}')
match = [d for d in data if d['attributes']['identifier'] == bundle]
if not match:
    fail(f'Bundle ID {bundle} is not registered in this Apple account (found {len(data)})')
print(match[0]['attributes']['seedId'])
