"""Store signing for the iPhone upload, done with the App Store Connect API key.

  asc_sign.py create KEY_ID ISSUER P8 BUNDLE OUTDIR   -> makes a distribution
      certificate and an App Store profile for this run, writes OUTDIR/dist.p12,
      OUTDIR/app.mobileprovision and OUTDIR/ids.json (+ prints name and team).
  asc_sign.py delete KEY_ID ISSUER P8 OUTDIR           -> removes that profile and
      certificate again, so the account never fills up (Apple allows only a few).

Errors are printed as GitHub annotations without secrets.
"""
import base64, json, os, secrets, sys, time, urllib.error, urllib.parse, urllib.request

import jwt
from cryptography import x509
from cryptography.hazmat.primitives import hashes, serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives.serialization import pkcs12
from cryptography.x509.oid import NameOID

API = 'https://api.appstoreconnect.apple.com/v1'


def fail(msg):
    print(f'::error::asc_sign: {msg}', file=sys.stderr)
    sys.exit(1)


def call(tok, method, path, body=None, ok_missing=False):
    req = urllib.request.Request(API + path, method=method, headers={'Authorization': f'Bearer {tok}', 'Content-Type': 'application/json'},
                                 data=json.dumps(body).encode() if body is not None else None)
    try:
        with urllib.request.urlopen(req) as r:
            raw = r.read()
            return json.loads(raw) if raw else {}
    except urllib.error.HTTPError as e:
        if ok_missing and e.code == 404:
            return {}
        fail(f'{method} {path.split("?")[0]} -> HTTP {e.code}: ' + e.read().decode('utf-8', 'replace').replace('\n', ' ')[:700])


def token(key_id, issuer, p8):
    pem = open(p8).read().replace('\r', '')
    now = int(time.time())
    return jwt.encode({'iss': issuer, 'iat': now, 'exp': now + 1100, 'aud': 'appstoreconnect-v1'}, pem, algorithm='ES256', headers={'kid': key_id, 'typ': 'JWT'})


def create(key_id, issuer, p8, bundle, out):
    tok = token(key_id, issuer, p8)
    found = call(tok, 'GET', '/bundleIds?' + urllib.parse.urlencode({'filter[identifier]': bundle}))['data']
    found = [d for d in found if d['attributes']['identifier'] == bundle]
    if not found:
        # First upload for a new app: register its bundle ID.
        made = call(tok, 'POST', '/bundleIds', {'data': {'type': 'bundleIds', 'attributes': {
            'identifier': bundle, 'name': 'LabelLight', 'platform': 'IOS'}}})['data']
        found = [made]
        print(f'registered bundle ID {bundle}', file=sys.stderr)
    bid, team = found[0]['id'], found[0]['attributes']['seedId']

    key = rsa.generate_private_key(public_exponent=65537, key_size=2048)
    csr = x509.CertificateSigningRequestBuilder().subject_name(x509.Name([x509.NameAttribute(NameOID.COMMON_NAME, 'IMC CI')])) \
        .sign(key, hashes.SHA256())
    csr_b64 = base64.b64encode(csr.public_bytes(serialization.Encoding.DER)).decode()
    cert = call(tok, 'POST', '/certificates', {'data': {'type': 'certificates', 'attributes': {'certificateType': 'DISTRIBUTION', 'csrContent': csr_b64}}})['data']
    ids = {'cert': cert['id']}
    os.makedirs(out, exist_ok=True)
    json.dump(ids, open(f'{out}/ids.json', 'w'))
    der = base64.b64decode(cert['attributes']['certificateContent'])
    pw = secrets.token_hex(12)
    open(f'{out}/dist.p12', 'wb').write(pkcs12.serialize_key_and_certificates(
        b'dist', key, x509.load_der_x509_certificate(der), None,
        serialization.PrivateFormat.PKCS12.encryption_builder().kdf_rounds(2048).key_cert_algorithm(pkcs12.PBES.PBESv1SHA1And3KeyTripleDESCBC).hmac_hash(hashes.SHA1()).build(pw.encode())))
    open(f'{out}/p12.pw', 'w').write(pw)

    name = f'Launch Away CI {int(time.time())}'
    prof = call(tok, 'POST', '/profiles', {'data': {'type': 'profiles', 'attributes': {'name': name, 'profileType': 'IOS_APP_STORE'},
                                                    'relationships': {'bundleId': {'data': {'type': 'bundleIds', 'id': bid}},
                                                                      'certificates': {'data': [{'type': 'certificates', 'id': cert['id']}]}}}})['data']
    ids['profile'] = prof['id']
    json.dump(ids, open(f'{out}/ids.json', 'w'))
    open(f'{out}/app.mobileprovision', 'wb').write(base64.b64decode(prof['attributes']['profileContent']))
    print(json.dumps({'name': name, 'uuid': prof['attributes']['uuid'], 'team': team}))


def delete(key_id, issuer, p8, out):
    try:
        ids = json.load(open(f'{out}/ids.json'))
    except FileNotFoundError:
        return
    tok = token(key_id, issuer, p8)
    if ids.get('profile'):
        call(tok, 'DELETE', f'/profiles/{ids["profile"]}', ok_missing=True)
    if ids.get('cert'):
        call(tok, 'DELETE', f'/certificates/{ids["cert"]}', ok_missing=True)
    print('::notice::asc_sign: removed the run\'s certificate and profile', file=sys.stderr)


if __name__ == '__main__':
    a = [x.strip() for x in sys.argv[1:]]
    {'create': lambda: create(*a[1:6]), 'delete': lambda: delete(*a[1:5])}[a[0]]()
