"""Submit only the pinned task to the two official APIs. Never run returned code."""
import argparse
import concurrent.futures
import hashlib
import json
import os
from pathlib import Path
import re
import subprocess
import time

TASK_HASH = "646eafd0a67eca7b00e94166b8fe9781aaa6ddeb4186b831510dd797054371a6"
SERVICES = {
    "claude": ("https://api.anthropic.com/v1/messages", "ANTHROPIC_API_KEY",
               "x-api-key: {{ANTHROPIC_API_KEY}}"),
    "deepseek": ("https://api.deepseek.com/chat/completions", "DEEPSEEK_API_KEY",
                 "Authorization: Bearer {{DEEPSEEK_API_KEY}}"),
}


def generate(provider, model, task, output):
    url, key, header = SERVICES[provider]
    command = ["curl", "-q", "--silent", "--max-time", "120",
               "--variable", "%" + key, "--expand-header", header,
               "--header", "Content-Type: application/json", "--data-binary", "@-",
               "--write-out", "\\n%{http_code}", url]
    if provider == "claude":
        command.extend(["--header", "anthropic-version: 2023-06-01"])
    request = {"model": model, "max_tokens": 2048,
               "messages": [{"role": "user", "content": task}]}
    start = time.monotonic()
    proc = subprocess.run(command, input=json.dumps(request).encode(),
                          stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, check=False)
    duration = round(time.monotonic() - start, 3)
    raw, _, status = proc.stdout.rpartition(b"\n")
    record = {"provider": provider, "requested": model, "seconds": duration,
              "curl_exit": proc.returncode, "http": int(status) if status.isdigit() else 0,
              "task_sha256": TASK_HASH, "received": False}
    if proc.returncode or status != b"200":
        return record
    try:
        data = json.loads(raw)
        usage = data["usage"]
        if provider == "claude":
            code = "".join(p["text"] for p in data["content"] if p["type"] == "text")
            stop = data["stop_reason"]
            counts = ("input_tokens", "output_tokens", "cache_read_input_tokens",
                      "cache_creation_input_tokens")
        else:
            choice = data["choices"][0]
            code = choice["message"]["content"]
            stop = choice["finish_reason"]
            counts = ("prompt_tokens", "completion_tokens", "prompt_cache_hit_tokens",
                      "prompt_cache_miss_tokens")
        if not isinstance(code, str) or not code.strip():
            return record
        record.update(model=data["model"], stop=stop,
                      usage={k: usage[k] for k in counts if k in usage})
        (output / (provider + ".gd.txt")).write_text(code, encoding="utf-8")
        record["received"] = True
    except (ValueError, KeyError, TypeError, IndexError):
        record["invalid_response"] = True
    return record


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--claude", required=True, help="Available Claude model ID")
    parser.add_argument("--deepseek", required=True, help="Available DeepSeek model ID")
    parser.add_argument("--output", type=Path, required=True, help="New directory for drafts")
    parser.add_argument("--send", action="store_true", help="Make two billable API requests")
    args = parser.parse_args()
    task = Path(__file__).with_name("task.md").read_bytes()
    if hashlib.sha256(task).hexdigest() != TASK_HASH:
        parser.error("Unexpected task content or line endings")
    for model in [args.claude, args.deepseek]:
        if not re.fullmatch(r"[a-zA-Z0-9._:-]{1,100}", model):
            parser.error("Invalid model ID")
    if not args.send:
        print("Dry run. No requests sent. Task SHA256", TASK_HASH)
        return
    missing = [key for _, key, _ in SERVICES.values() if key not in os.environ]
    if missing:
        parser.error("Missing runtime bindings: " + ", ".join(missing))
    args.output.mkdir(mode=0o700, exist_ok=False)
    with concurrent.futures.ThreadPoolExecutor(max_workers=2) as pool:
        jobs = [pool.submit(generate, p, getattr(args, p), task.decode(), args.output)
                for p in SERVICES]
        results = [job.result() for job in jobs]
    (args.output / "usage.json").write_text(json.dumps(results, indent=2) + "\n")
    print("Drafts received:", sum(r["received"] for r in results))
    if not all(r["received"] for r in results):
        raise SystemExit(1)


if __name__ == "__main__":
    main()
