"""Prints the Apple Team ID for the Launch Away bundle ID, using the App Store Connect API key."""
import json, os, sys, time, urllib.request
import jwt  # pyjwt

key_id, issuer, key_path, bundle = sys.argv[1:5]
token = jwt.encode({'iss': issuer, 'iat': int(time.time()), 'exp': int(time.time()) + 600, 'aud': 'appstoreconnect-v1'},
                   open(key_path).read(), algorithm='ES256', headers={'kid': key_id, 'typ': 'JWT'})
req = urllib.request.Request(f'https://api.appstoreconnect.apple.com/v1/bundleIds?filter[identifier]={bundle}',
                             headers={'Authorization': f'Bearer {token}'})
data = json.load(urllib.request.urlopen(req))['data']
match = [d for d in data if d['attributes']['identifier'] == bundle]
if not match:
    sys.exit(f'Bundle ID {bundle} is not registered in this Apple account')
print(match[0]['attributes']['seedId'])
