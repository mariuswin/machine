"""A language model that plays the answers of a JSON file, in order.

    python3 model.py ANSWERS.json PORT

It speaks the Chat Completions protocol, so Schemer takes it for Ollama. An
answer is {"calls": [[tool, arguments], ...]} or {"text": "..."}; the text
comes a few letters at a time, as from a real one.
"""
import json
import sys
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

answers = json.load(open(sys.argv[1]))
asked = 0


class Model(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def send(self, delta, finish=None, **more):
        choice = {"index": 0, "delta": delta, "finish_reason": finish}
        chunk = {"id": "demo", "object": "chat.completion.chunk", "model": "demo",
                 "choices": [choice], **more}
        self.wfile.write(f"data: {json.dumps(chunk)}\n\n".encode())
        self.wfile.flush()

    def do_POST(self):
        global asked
        self.rfile.read(int(self.headers["content-length"]))
        time.sleep(0.5)
        answer = answers[min(asked, len(answers) - 1)]
        asked += 1
        self.send_response(200)
        self.send_header("content-type", "text/event-stream")
        self.end_headers()
        text = answer.get("text", "")
        for i in range(0, len(text), 6):
            self.send({"content": text[i:i + 6]})
            time.sleep(0.035)
        calls = answer.get("calls", [])
        for i, (name, arguments) in enumerate(calls):
            function = {"name": name, "arguments": json.dumps(arguments)}
            self.send({"tool_calls": [{"index": i, "id": f"call{asked}_{i}",
                                       "type": "function", "function": function}]})
        self.send({}, "tool_calls" if calls else "stop",
                  usage={"prompt_tokens": 4210, "completion_tokens": 180, "total_tokens": 4390})
        self.wfile.write(b"data: [DONE]\n\n")


ThreadingHTTPServer(("127.0.0.1", int(sys.argv[2])), Model).serve_forever()
