"""Mock scheduler: deliberately does not implement Apple signing or iOS APIs."""
import unittest

APPS = ("sidestore", "anixart", "tiktok")
HOURS = (4, 8, 12)

class Lab:
    def __init__(self):
        self.expiry = dict.fromkeys(APPS, 168)
        self.vpn = "user"
        self.paired = True
        self.auth = True
        self.wifi = True
        self.data = {a: a + "-marker" for a in APPS}

    def run(self, now, failures=()):
        original = self.vpn
        if self.expiry["sidestore"] <= now:
            return "bootstrap-required"
        if not self.paired or not self.auth or not self.wifi:
            return "retry"
        try:
            self.vpn = "loopback"
            for app in APPS:
                if app not in failures and self.expiry[app] > now:
                    self.expiry[app] = now + 168
            return "retry" if failures or any(t <= now for t in self.expiry.values()) else "ok"
        finally:
            self.vpn = original

    def due(self, now):
        return [a for a, t in self.expiry.items() if t - now <= 48]

class Tests(unittest.TestCase):
    def test_year(self):
        m = Lab()
        for d in range(365):
            self.assertEqual(m.run(24*d + 4), "ok")
            self.assertEqual(m.vpn, "user")
        self.assertEqual(len(m.expiry), 3)

    def test_partial(self):
        m = Lab()
        self.assertEqual(m.run(4, ("tiktok",)), "retry")
        self.assertEqual(m.expiry["tiktok"], 168)
        self.assertEqual(m.run(8), "ok")
        self.assertEqual(m.expiry["tiktok"], 176)

    def test_offline(self):
        m = Lab()
        m.wifi = False
        self.assertEqual(m.run(4), "retry")
        self.assertEqual(m.expiry, dict.fromkeys(APPS, 168))
        m.wifi = True
        self.assertEqual(m.run(12), "ok")

    def test_pairing(self):
        m = Lab()
        m.paired = False
        self.assertEqual(m.run(4), "retry")

    def test_auth(self):
        m = Lab()
        m.auth = False
        self.assertEqual(m.run(4), "retry")

    def test_expired_signer(self):
        m = Lab()
        self.assertEqual(m.run(168), "bootstrap-required")

    def test_expired_payload_not_reported_success(self):
        m = Lab()
        m.expiry["tiktok"] = 4
        self.assertEqual(m.run(4), "retry")

    def test_alert(self):
        m = Lab()
        self.assertEqual(m.due(119), [])
        self.assertCountEqual(m.due(120), APPS)

    def test_vpn_restore_on_partial(self):
        m = Lab()
        m.run(4, ("anixart",))
        self.assertEqual(m.vpn, "user")

    def test_mock_data_retained(self):
        m = Lab()
        old = dict(m.data)
        m.run(4)
        self.assertEqual(m.data, old)

if __name__ == "__main__":
    unittest.main()
