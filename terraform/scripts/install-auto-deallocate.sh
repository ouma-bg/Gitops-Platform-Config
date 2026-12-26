#!/usr/bin/env bash
set -euo pipefail
install -d -m 755 /usr/local/lib/gitops-academic
cat > /usr/local/lib/gitops-academic/deallocate.py <<'PY'
#!/usr/bin/env python3
import json, urllib.request, os, sys, time, datetime
from pathlib import Path

# Charge cumulative uptime across restarts, using the persistent data disk.
# Stop requesting compute after 3h45/day, leaving 15 minutes for Azure's
# asynchronous deallocation within the forecast of four billed hours/day.
if '--budget-guard' in sys.argv:
    ledger = Path('/var/lib/rancher/academic-runtime-budget.json')
    day = datetime.datetime.now(datetime.timezone.utc).date().isoformat()
    boot = Path('/proc/sys/kernel/random/boot_id').read_text().strip()
    uptime = float(Path('/proc/uptime').read_text().split()[0])
    old = json.loads(ledger.read_text()) if ledger.exists() else {}
    same_day = old.get('day') == day
    delta = max(0, uptime - old.get('uptime', 0)) if old.get('boot') == boot else uptime
    used = (old.get('used_seconds', 0) if same_day else 0) + delta
    # Atomic update, never put access tokens in this ledger.
    temporary = ledger.with_suffix('.tmp')
    temporary.write_text(json.dumps({'day':day,'boot':boot,'uptime':uptime,'used_seconds':used}))
    os.chmod(temporary, 0o600)
    temporary.replace(ledger)
    print('Academic daily runtime charged:', int(used), 'seconds; limit:', 13500)
    if used < 13500:
        raise SystemExit(0)
def read_json(url, headers):
    req = urllib.request.Request(url, headers=headers)
    with urllib.request.urlopen(req, timeout=30) as response:
        return json.load(response)
metadata = read_json('http://169.254.169.254/metadata/instance/compute?api-version=2021-02-01', {'Metadata':'true'})
token = read_json('http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fmanagement.azure.com%2F', {'Metadata':'true'})
url = 'https://management.azure.com' + metadata['resourceId'] + '/deallocate?api-version=2024-07-01'
request = urllib.request.Request(url, data=b'', method='POST', headers={'Authorization':'Bearer '+token['access_token']})
try:
    with urllib.request.urlopen(request, timeout=60) as response:
        print('Self-deallocation accepted: HTTP', response.status)
except Exception as error:
    # No request headers, bearer token or metadata credentials in logs.
    print('Self-deallocation failed:', type(error).__name__)
    raise SystemExit(1)
PY
chmod 700 /usr/local/lib/gitops-academic/deallocate.py
cat > /etc/systemd/system/gitops-auto-deallocate.service <<'UNIT'
[Unit]
Description=Azure academic VM self-deallocation with managed identity
Wants=network-online.target
After=network-online.target
[Service]
Type=oneshot
ExecStart=/usr/bin/python3 /usr/local/lib/gitops-academic/deallocate.py
Restart=on-failure
RestartSec=300
User=root
NoNewPrivileges=true
ProtectHome=true
ProtectSystem=strict
PrivateTmp=true
UNIT
cat > /etc/systemd/system/gitops-auto-deallocate.timer <<'UNIT'
[Unit]
Description=Deallocate Azure VM four hours after every boot
[Timer]
OnBootSec=4h
AccuracySec=1min
Unit=gitops-auto-deallocate.service
[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now gitops-auto-deallocate.timer
cat > /etc/systemd/system/gitops-daily-budget.service <<'UNIT'
[Unit]
Description=Cumulative academic VM runtime guard across restarts
Wants=network-online.target
After=network-online.target
RequiresMountsFor=/var/lib/rancher
[Service]
Type=oneshot
ExecStart=/usr/bin/python3 /usr/local/lib/gitops-academic/deallocate.py --budget-guard
User=root
NoNewPrivileges=true
ProtectHome=true
PrivateTmp=true
UNIT
cat > /etc/systemd/system/gitops-daily-budget.timer <<'UNIT'
[Unit]
Description=Check persistent daily academic runtime every minute
[Timer]
OnBootSec=30s
OnUnitActiveSec=60s
AccuracySec=5s
Unit=gitops-daily-budget.service
[Install]
WantedBy=timers.target
UNIT
systemctl daemon-reload
systemctl enable --now gitops-daily-budget.timer
systemctl list-timers gitops-auto-deallocate.timer --no-pager
