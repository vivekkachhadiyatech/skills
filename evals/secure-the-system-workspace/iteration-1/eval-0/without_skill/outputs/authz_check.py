"""Reference authorization check for the design in design.md.
Both gates must pass: RBAC (what action) AND tenant scope (which rows).
Run: python3 authz_check.py
"""

ROLE_PERMS = {
    "viewer":  {"read"},
    "manager": {"read", "write"},
    "admin":   {"read", "write", "manage_users", "manage_keys"},
}


def authorize(principal, action, resource):
    """principal & resource carry a tenant_id from the SESSION/KEY, never the request.
    Returns True only if role grants the action AND tenants match."""
    if action not in ROLE_PERMS.get(principal["role"], set()):
        return False                     # RBAC gate
    return principal["tenant_id"] == resource["tenant_id"]  # IDOR gate


def demo():
    admin_a   = {"role": "admin",   "tenant_id": "A"}
    manager_a = {"role": "manager", "tenant_id": "A"}
    viewer_a  = {"role": "viewer",  "tenant_id": "A"}
    row_a = {"tenant_id": "A"}
    row_b = {"tenant_id": "B"}

    # RBAC
    assert authorize(manager_a, "write", row_a) is True
    assert authorize(viewer_a, "write", row_a) is False          # viewer can't write
    assert authorize(manager_a, "manage_users", row_a) is False  # only admin
    assert authorize(admin_a, "manage_keys", row_a) is True

    # Tenant isolation (the IDOR defense) — same role, wrong tenant = denied
    assert authorize(admin_a, "read", row_b) is False
    assert authorize(manager_a, "write", row_b) is False
    print("all authz checks pass")


if __name__ == "__main__":
    demo()
