# SPDX-License-Identifier: GPL-3.0-or-later

# stands in for llama-server and writes faster than any real model could on a CI machine.

import json
import re
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

THOUGHTS = "The user wants a long answer, so I'll go through it step by step. " * 60
REPLY = """## Reversing a string

This swaps the **first** and `last` characters until they meet:

```c
void reverse(char *text)
{
    for (size_t i = 0, j = strlen(text); i < j; i++, j--) {
        char kept = text[i]; text[i] = text[j - 1]; text[j - 1] = kept;
    }
}
```

1. It works in place, so it needs no extra memory.
   - The caller has to own the string.
2. An empty string is left alone.

| Input | Output |
|---|---|
| abc | cba |
| | |

> It counts bytes, so accented letters come out wrong.

""" * 12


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
        for kind, text in (("reasoning_content", THOUGHTS), ("content", REPLY)):
            for piece in re.findall(r"\s*\S+|\s+$", text):
                event = {"choices": [{"delta": {kind: piece}}]}
                self.wfile.write(f"data: {json.dumps(event)}\n\n".encode())
                time.sleep(1 / 150)


ThreadingHTTPServer(("127.0.0.1", 8098), Handler).serve_forever()
