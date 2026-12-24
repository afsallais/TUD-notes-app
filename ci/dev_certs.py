#!/usr/bin/env python3
"""Keeps CI from filling the account with development certificates.

Each Release run signs on a fresh machine, so Xcode makes a new Apple
Development certificate every time. This script notes the development
certificates that exist before the build (`snapshot`) and afterwards revokes
only the ones created since (`revoke-new`). Distribution certificates are
never listed or touched, and without a snapshot nothing is revoked.

Uses only the standard library and the openssl command.
Environment: ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_PATH.
"""
import base64
import json
import os
import subprocess
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

API = "https://api.appstoreconnect.apple.com/v1/certificates"
DEV_TYPES = ("DEVELOPMENT", "IOS_DEVELOPMENT")


def b64url(data: bytes) -> str:
    return base64.urlsafe_b64encode(data).rstrip(b"=").decode()


def der_to_raw(der: bytes) -> bytes:
    """ECDSA signature: ASN.1 DER (openssl) to the 64-byte r||s a JWT needs."""
    if der[0] != 0x30:
        raise ValueError("not a DER sequence")
    i = 2 if der[1] < 0x80 else 2 + (der[1] & 0x7F)
    parts = []
    for _ in range(2):
        if der[i] != 0x02:
            raise ValueError("expected an integer")
        length = der[i + 1]
        value = der[i + 2:i + 2 + length].lstrip(b"\x00")
        if len(value) > 32:
            raise ValueError("integer too long")
        parts.append(value.rjust(32, b"\x00"))
        i += 2 + length
    return parts[0] + parts[1]


def token(key_id: str, issuer: str, key_path: str) -> str:
    header = {"alg": "ES256", "kid": key_id, "typ": "JWT"}
    now = int(time.time())
    payload = {"iss": issuer, "iat": now, "exp": now + 600, "aud": "appstoreconnect-v1"}
    signing_input = (b64url(json.dumps(header).encode()) + "." + b64url(json.dumps(payload).encode())).encode()
    der = subprocess.run(["openssl", "dgst", "-sha256", "-sign", key_path],
                         input=signing_input, capture_output=True, check=True).stdout
    return signing_input.decode() + "." + b64url(der_to_raw(der))


def request(method: str, url: str, jwt: str):
    req = urllib.request.Request(url, method=method, headers={"Authorization": f"Bearer {jwt}"})
    with urllib.request.urlopen(req, timeout=30) as response:
        body = response.read()
        return json.loads(body) if body else None


def development_certificates(jwt: str) -> dict:
    query = urllib.parse.urlencode({
        "filter[certificateType]": ",".join(DEV_TYPES),
        "fields[certificates]": "certificateType,name,displayName",
        "limit": "200",
    })
    found = {}
    url = f"{API}?{query}"
    while url:
        page = request("GET", url, jwt)
        for item in page.get("data", []):
            attributes = item.get("attributes", {})
            if attributes.get("certificateType") in DEV_TYPES:
                found[item["id"]] = attributes.get("displayName") or attributes.get("name") or ""
        url = page.get("links", {}).get("next")
    return found


def main() -> int:
    if len(sys.argv) != 3 or sys.argv[1] not in ("snapshot", "revoke-new"):
        print("usage: dev_certs.py snapshot|revoke-new <file>")
        return 2
    command, path = sys.argv[1], sys.argv[2]
    jwt = token(os.environ["ASC_KEY_ID"], os.environ["ASC_ISSUER_ID"], os.environ["ASC_KEY_PATH"])
    current = development_certificates(jwt)

    if command == "snapshot":
        with open(path, "w") as f:
            json.dump(sorted(current), f)
        print(f"{len(current)} development certificate(s) before this run.")
        return 0

    if not os.path.exists(path):
        print("No snapshot from before the build, so nothing is revoked.")
        return 0
    with open(path) as f:
        before = set(json.load(f))
    new = {cid: name for cid, name in current.items() if cid not in before}
    if not new:
        print("This run created no development certificate.")
        return 0
    for cid, name in new.items():
        try:
            request("DELETE", f"{API}/{cid}", jwt)
            print(f"Revoked the development certificate this run created: {name} ({cid}).")
        except urllib.error.HTTPError as error:
            print(f"::warning::Couldn't revoke development certificate {cid} (HTTP {error.code}). "
                  "Revoke it at developer.apple.com > Certificates.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
