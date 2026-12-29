"""Load just the existing, public client settings."""
import json
from pathlib import Path
import re


def client_defines(path, sync=False):
    if not path:
        return {}
    file = Path(path)
    if not file.is_file() or file.is_symlink():
        raise SystemExit('Expected a local public Supabase configuration file')
    data = json.loads(file.read_text())
    origin = data.get('SUPABASE_URL', '').strip().rstrip('/')
    public = data.get('SUPABASE_PUBLISHABLE_KEY', '').strip()
    if not re.fullmatch(r'https://[a-z0-9]{20}\.supabase\.co', origin):
        raise SystemExit('Invalid project origin')
    if not re.fullmatch(r'sb_publishable_[A-Za-z0-9_-]{20,}', public):
        raise SystemExit('An existing client publishable key is required')
    if sync:
        # The Mac build runs the normal sign-in and cloud sync.
        return {'SUPABASE_URL': origin, 'SUPABASE_PUBLISHABLE_KEY': public}
    # The iPhone trial only verifies the address; it has no sync SDK plugins.
    return {'SUBTRACK_MAC_AUTH_ORIGIN': origin, 'SUBTRACK_MAC_AUTH_PUBLIC_KEY': public}
