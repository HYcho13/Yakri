"""Generate local-only credentials outside Git; never prints the key values."""
from pathlib import Path
import secrets
destination = Path.home() / '.yakri' / 'inventory-demo.env'
destination.parent.mkdir(mode=0o700, parents=True, exist_ok=True)
if not destination.exists():
    destination.write_text('\n'.join(f'{key}={secrets.token_hex(32)}' for key in ['MYSQL_ROOT_PASSWORD', 'MYSQL_PASSWORD', 'INVENTORY_CONNECTOR_KEY'])+'\n')
    destination.chmod(0o600)
print(f'Local credentials ready: {destination}')
