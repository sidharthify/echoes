# SPDX-License-Identifier: GPL-3.0-or-later

# stands in for llama-server and writes faster than any real model could on a CI machine.

import json
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        body = json.dumps({"data": [{"id": "fast"}]}).encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_POST(self):
        self.rfile.read(int(self.headers["Content-Length"]))
        self.send_response(200)
        self.end_headers()
        for kind in ("reasoning_content", "content"):
            for number in range(1200):
                self.send(kind, f"word{number} ")
                if number % 40 == 39:
                    self.send(kind, "\n\n")
                time.sleep(1 / 200)

    def send(self, kind, text):
        event = {"choices": [{"delta": {kind: text}}]}
        self.wfile.write(f"data: {json.dumps(event)}\n\n".encode())


ThreadingHTTPServer(("127.0.0.1", 8098), Handler).serve_forever()
