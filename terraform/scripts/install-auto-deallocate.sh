#!/usr/bin/env bash
set -euo pipefail
install -d -m 755 /usr/local/lib/gitops-academic
cat > /usr/local/lib/gitops-academic/deallocate.py <<'PY'
#!/usr/bin/env python3
import json, urllib.request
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
systemctl list-timers gitops-auto-deallocate.timer --no-pager
