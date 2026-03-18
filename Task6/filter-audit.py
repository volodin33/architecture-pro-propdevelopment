#!/usr/bin/env python3

import json
import sys
import re
from pathlib import Path

AUDIT_LOG = sys.argv[1] if len(sys.argv) > 1 else "./audit-logs/audit.log"
OUTPUT    = "./audit-extract.json"

def is_system(username: str) -> bool:
    return username.startswith("system:")

def is_privileged(event: dict) -> bool:
    containers = (event.get("requestObject") or {}).get("spec", {}).get("containers", [])
    return any(c.get("securityContext", {}).get("privileged") for c in containers)

def is_kubeadm(event: dict) -> bool:
    return "kubeadm" in (event.get("userAgent") or "")

def has_dangerous_role(event: dict) -> bool:
    req = event.get("requestObject") or {}
    role = (req.get("roleRef") or {}).get("name", "")
    subjects = req.get("subjects") or []
    dangerous_role = bool(re.search(r"cluster-admin|admin|edit|impersonat", role, re.I))
    sa_in_user_ns = any(
        s.get("kind") == "ServiceAccount" and
        not re.match(r"^(kube-|local-path|$)", s.get("namespace", ""))
        for s in subjects
    )
    return dangerous_role or sa_in_user_ns

RULES = {
    "1_secrets_get": lambda e: (
        e["objectRef"].get("resource") == "secrets" and
        e["verb"] == "get" and
        not is_system(e["user"]["username"])
    ),
    "2_exec": lambda e: (
        e["verb"] == "create" and
        e["objectRef"].get("subresource") == "exec"
    ),
    "3_privileged_pod": lambda e: (
        e["objectRef"].get("resource") == "pods" and
        e["verb"] == "create" and
        is_privileged(e) and
        not is_system(e["user"]["username"])
    ),
    "4_audit_policy": lambda e: (
        e["verb"] in ("delete", "update", "patch") and
        re.search(r"audit-policy", e["objectRef"].get("name") or "", re.I)
    ),
    "5_rolebinding_escalation": lambda e: (
        e["objectRef"].get("resource") in ("rolebindings", "clusterrolebindings") and
        e["verb"] == "create" and
        not is_system(e["user"]["username"]) and
        not is_kubeadm(e) and
        has_dangerous_role(e)
    ),
}

suspicious = []

with open(AUDIT_LOG) as f:
    for line in f:
        try:
            e = json.loads(line)
        except json.JSONDecodeError:
            continue

        if e.get("stage") != "ResponseComplete":
            continue

        for rule_name, rule_fn in RULES.items():
            try:
                if rule_fn(e):
                    e["_rule"] = rule_name
                    suspicious.append(e)
                    break
            except (KeyError, TypeError):
                continue

# Вывод и сохранение
for rule_name in RULES:
    matches = [e for e in suspicious if e.get("_rule") == rule_name]
    print(f"\n==> {rule_name} ({len(matches)} событий)")
    for e in matches:
        print(f"  [{e['stageTimestamp']}] "
              f"verb={e['verb']} "
              f"resource={e['objectRef'].get('resource')} "
              f"name={e['objectRef'].get('name')} "
              f"ns={e['objectRef'].get('namespace')} "
              f"user={e['user']['username']} "
              f"status={e['responseStatus'].get('code')}")

Path(OUTPUT).write_text(json.dumps(suspicious, indent=2, ensure_ascii=False))
print(f"\n✓ {len(suspicious)} подозрительных событий сохранены в {OUTPUT}")