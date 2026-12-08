#!/bin/sh
# Starts Immich ML on [::]:3003 (Railway's private network is IPv6), unless the service
# has less memory than the models need. Then it answers 503 to every request: the server's
# availability check marks machine learning unhealthy and skips it, uploads and browsing
# keep working, and Railway sees a running service instead of a crash loop.
FLOOR_MB="${ML_MEMORY_FLOOR_MB:-1400}"
if [ "${MEMORY_CHECK:-true}" != false ] && [ -r /sys/fs/cgroup/memory.max ]; then
	max=$(cat /sys/fs/cgroup/memory.max)
	if [ "$max" != max ] && [ "$max" -lt $((FLOOR_MB * 1024 * 1024)) ]; then
		msg="Immich machine learning is off: this service has $((max / 1024 / 1024)) MB of memory and the models need about ${FLOOR_MB} MB. Photos upload and display without it; smart search, face recognition and OCR wait until the limit is raised (Hobby plan) or MEMORY_CHECK=false is set."
		echo "NOTICE: $msg" >&2
		export MSG="$msg"
		exec python3 -c '
import os, http.server
msg = os.environ["MSG"].encode()
class H(http.server.BaseHTTPRequestHandler):
    def reply(self):
        self.send_response(503); self.send_header("content-type", "text/plain"); self.end_headers(); self.wfile.write(msg + b"\n")
    do_GET = do_POST = do_HEAD = reply
    def log_message(self, *a): pass
class S(http.server.ThreadingHTTPServer):
    address_family = __import__("socket").AF_INET6
S(("::", int(os.environ.get("IMMICH_PORT", "3003"))), H).serve_forever()
'
	fi
fi
exec python -m immich_ml
