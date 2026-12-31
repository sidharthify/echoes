# SPDX-License-Identifier: GPL-3.0-or-later

# stands in for llama-server and SearXNG, with the same replies every time and faster than any
# real model could write them on a CI machine.

import json
import re
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

MODELS = [
    {
        "id": "fast-26b",
        "tags": ["fast"],
        "status": {"value": "loaded"},
        "architecture": {"input_modalities": ["text", "image"]},
        "meta": {"n_ctx": 16384},
    },
    {"id": "careful-30b", "tags": ["deep thinking"], "status": {"value": "unloaded"}},
    {"id": "tiny-2b", "tags": ["tiny"], "status": {"value": "unloaded", "failed": True}},
]
RESULTS = {
    "results": [
        {
            "title": "Lighthouses of the Baltic",
            "url": "http://127.0.0.1:8098/page",
            "content": "There are over two hundred of them.",
        }
    ]
}

CODE = """## Reversing a string

This swaps the **first** and `last` characters until they meet:

```c
void reverse(char *text)
{
    // stops in the middle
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
| a longer one | eno regnol a |

> It counts bytes, so accented letters come out wrong.

"""
MATH = r"""The roots of \(ax^2 + bx + c = 0\) are

$$x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}$$

If \(b^2 - 4ac < 0\) there are none among the real numbers, and it costs $5 to find out.
"""
REPLIES = {
    "Go.": CODE * 12,
    "code": CODE,
    "math": MATH,
    "lighthouses": "There are over two hundred lighthouses on the Baltic coast.",
}
SHORT = "Soup is a good start. Simmer the lentils until they fall apart, then stir in the spinach."


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.answer(RESULTS if self.path.startswith("/search") else {"data": MODELS})

    def do_POST(self):
        prompt = json.loads(self.rfile.read(int(self.headers["Content-Length"])))
        if self.path == "/models/unload":
            self.answer({"success": True})
            return

        self.send_response(200)
        self.end_headers()
        turns = prompt["messages"]
        question = str([turn for turn in turns if turn["role"] == "user"][-1]["content"])
        if "tools" in prompt and turns[-1]["role"] != "tool":
            self.call("search", {"query": question})
            return
        is_long = question == "Go."
        self.write("reasoning_content", "They want an answer, so I'll go step by step. " * (60 if is_long else 4))
        # long enough for a test to see it think.
        time.sleep(2)
        reply = next((reply for key, reply in REPLIES.items() if key in question), SHORT)
        self.write("content", reply)
        self.send({"choices": [{"delta": {}}], "timings": {"predicted_per_second": 63.4, "prompt_n": 900, "predicted_n": 340}})

    def answer(self, value):
        body = json.dumps(value).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def write(self, kind, text):
        for piece in re.findall(r"\s*\S+|\s+$", text):
            self.send({"choices": [{"delta": {kind: piece}}]})
            time.sleep(1 / 150)

    def call(self, name, arguments):
        function = {"name": name, "arguments": json.dumps(arguments)}
        call = {"index": 0, "id": "1", "type": "function", "function": function}
        self.send({"choices": [{"delta": {"tool_calls": [call]}, "finish_reason": "tool_calls"}]})

    def send(self, event):
        self.wfile.write(f"data: {json.dumps(event)}\n\n".encode())


ThreadingHTTPServer(("127.0.0.1", 8098), Handler).serve_forever()
