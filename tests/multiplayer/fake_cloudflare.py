#!/usr/bin/env python3
"""Cloudflare and "what is my address", both pretend. State in FOLDER: ip, content, mode (ok, down, denied, other). Usage: fake_cloudflare.py PORT FOLDER"""
import http.server, json, pathlib, sys
d = pathlib.Path(sys.argv[2])
def get(n, default=""): return (d / n).read_text().strip() if (d / n).exists() else default
class H(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a): pass
    def say(self, code, body):
        b = body.encode(); self.send_response(code); self.send_header("Content-Length", str(len(b))); self.end_headers(); self.wfile.write(b)
    def record(self): return {"success": True, "result": {"id": "abc123", "name": "play.example.net" if get("mode") != "other" else "mail.example.net", "type": "A", "content": get("content"), "proxied": False}}
    def handle_all(self):
        with (d / "calls").open("a") as f: f.write(self.command + " " + self.path + "\n")
        if self.path == "/ip": return self.say(200, get("ip"))
        if get("mode") == "down": return self.say(503, "")
        if self.headers.get("Authorization") != "Bearer secret-token" or get("mode") == "denied": return self.say(200, json.dumps({"success": False, "errors": [{"message": "no"}]}))
        if self.path != "/v4/zones/f00d/dns_records/abc123": return self.say(404, "{}")
        if self.command == "PATCH": (d / "content").write_text(json.loads(self.rfile.read(int(self.headers["Content-Length"])))["content"])
        self.say(200, json.dumps(self.record()))
    do_GET = do_PATCH = handle_all
http.server.ThreadingHTTPServer(("127.0.0.1", int(sys.argv[1])), H).serve_forever()
