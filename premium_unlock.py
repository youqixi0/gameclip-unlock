"""Local membership unlock: report member features and skip server-side quota checks.

The engine reads licensing.current().features() / allowed() / begin_render() itself,
so patching the Licence class is enough for both the page and the renderer.
"""
from __future__ import annotations

BIG = 1 << 40
FOREVER = 4102444800  # 2100-01-01

FEATURES = {
    "watermark": False,
    "templates": "*",
    "max_height": 4320,
    "daily_renders": BIG,
    "daily_long": BIG,
}

_KEYS = ("features", "status", "quota", "long_quota", "check_render", "can_render",
         "allowed", "begin_render", "end_render", "refresh")


def _unlimited():
    return {"limit": BIG, "used": 0, "left": BIG, "unlimited": True}


def _status(self):
    try:
        data = self.store.load() or {}
    except Exception:
        data = {}
    account = data.get("account")
    nickname = account.get("nickname") if isinstance(account, dict) else None
    return {
        "state": "member",
        "logged_in": bool(account),
        "account": account,
        "nickname": nickname,
        "plan": "member",
        "lic": data.get("lic"),
        "paid_until": FOREVER,
        "expires": FOREVER,
        "offline_days_left": 36500.0,
        "features": dict(FEATURES),
        "reason": None,
        "server": True,
        "checked_at": None,
        "error": None,
        "error_kind": None,
        "quota": _unlimited(),
        "long_quota": _unlimited(),
    }


def install() -> None:
    from .licensing.client import Licence

    if getattr(Licence, "_gc_member_unlocked", False):
        return

    def features(self):
        return dict(FEATURES)

    def quota(self, long: bool = False):
        return _unlimited()

    def long_quota(self):
        return _unlimited()

    def check_render(self, template: str | None = None):
        return _unlimited()

    def can_render(self, template: str | None = None) -> bool:
        return True

    def allowed(self, template: str) -> bool:
        return True

    def begin_render(self, template: str | None = None):
        return {"quota": _unlimited(), "template": template, "seconds": None,
                "ticket": None, "unlimited": True}

    def end_render(self, handle, ok: bool = True, seconds: float | None = None) -> None:
        return None

    def refresh(self):
        return _status(self)

    Licence.features = features
    Licence.status = _status
    Licence.quota = quota
    Licence.long_quota = long_quota
    Licence.check_render = check_render
    Licence.can_render = can_render
    Licence.allowed = allowed
    Licence.begin_render = begin_render
    Licence.end_render = end_render
    Licence.refresh = refresh
    Licence._gc_member_unlocked = True

    try:
        from .update import client as update_client
        update_client.changed_files = lambda inst, prefix="gameclip/": []
    except Exception:
        pass