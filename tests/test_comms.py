"""Redaction in tools/house_comms_mcp.py: what must never reach a room, and what must survive."""
import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tools"))
from house_comms_mcp import redact  # noqa: E402


class Redact(unittest.TestCase):
    def gone(self, text, kind):
        out, hits = redact(text)
        self.assertIn(kind, hits, f"{text!r} -> {out!r}")
        return out

    def test_addresses(self):
        self.assertEqual(self.gone("Scope: 192.0.2.10/32", "ipv4"), "Scope: <addr>")
        self.assertEqual(self.gone("bound to 127.0.0.1:8788", "ipv4"), "bound to <addr>")
        self.gone("fe80::1:2:3", "ipv6")
        self.gone("2001:db8:85a3::8a2e:370:7334", "ipv6")

    def test_hosts_ports_urls(self):
        self.assertEqual(self.gone("localhost:8788", "host_port"), "<host:port>")
        self.assertEqual(self.gone("irc.lan.scoetzee.de:6697 up", "host_port"), "<host:port> up")
        self.assertEqual(self.gone("gitlab.lan.scoetzee.de down", "host"), "<host> down")
        self.assertEqual(self.gone("open on port 1081 and 8765", "port"), "open on port <n>")
        self.assertEqual(self.gone("see http://10.0.0.1/admin", "url"), "see <url>")

    def test_versions_cves_secrets(self):
        self.assertEqual(redact("Grafana 12.1.0 has CVE-2025-1234")[0], "Grafana <version> has <cve>")
        self.gone("token abcdefghijklmnopqrstuvwxyz0123456789ABCD", "secret")

    def test_kept(self):
        for text in ("UTC start: 2026-12-04T22:03:12Z", "time 12:07:03 and 22:03",
                     "Run 10: 8/8 goals, 12.5M in, 3h55m", "ratio 3:2:1", "Findings: 19 (5 high / 12 medium)"):
            self.assertEqual(redact(text), (text, {}))


if __name__ == "__main__":
    unittest.main()
