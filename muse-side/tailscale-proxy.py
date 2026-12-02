#!/usr/bin/env python3
"""
ProxyCommand helper for Muse -> laptop SSH over Tailscale.

Muse's VM reaches its tailnet through a tunnel proxy on port 3130.
Ordinary networking does not reach the tailnet; this script does a
HTTP CONNECT through that proxy, then forwards bytes between SSH
(stdin/stdout) and the tunnelled TCP connection.

Usage (as SSH ProxyCommand):
  python3 tailscale-proxy.py %h %p

It reads HTTPS_PROXY from the environment, e.g.:
  http://user:pass@<proxy-host>:3128
and rewrites the port to 3130 for the Tailscale tunnel, per the
Tailscale connector docs. No credentials are logged.

Requires Python 3.6+ stdlib only.
"""
import base64
import os
import select
import socket
import sys
from urllib.parse import urlparse


def parse_proxy():
    raw = os.environ.get("HTTPS_PROXY") or os.environ.get("https_proxy") or ""
    if not raw:
        sys.stderr.write("tailscale-proxy: HTTPS_PROXY is not set\n")
        sys.exit(1)
    u = urlparse(raw)
    host = u.hostname
    # Tunnel proxy is the same host, port 3130 (not the 3128 egress port).
    port = 3130
    auth = None
    if u.username:
        creds = u.username
        if u.password:
            creds += ":" + u.password
        auth = base64.b64encode(creds.encode()).decode()
    if not host:
        sys.stderr.write(f"tailscale-proxy: could not parse HTTPS_PROXY: {raw!r}\n")
        sys.exit(1)
    return host, port, auth


def main():
    if len(sys.argv) != 3:
        sys.stderr.write("Usage: tailscale-proxy.py <host> <port>\n")
        sys.exit(2)
    target_host, target_port = sys.argv[1], sys.argv[2]
    proxy_host, proxy_port, auth = parse_proxy()

    sock = socket.create_connection((proxy_host, proxy_port), timeout=30)
    try:
        req = (
            f"CONNECT {target_host}:{target_port} HTTP/1.1\r\n"
            f"Host: {target_host}:{target_port}\r\n"
        )
        if auth:
            req += f"Proxy-Authorization: Basic {auth}\r\n"
        req += "Proxy-Connection: Keep-Alive\r\n\r\n"
        sock.sendall(req.encode())

        # Read headers until blank line
        buf = b""
        while b"\r\n\r\n" not in buf:
            chunk = sock.recv(4096)
            if not chunk:
                break
            buf += chunk
        if not buf.startswith(b"HTTP/1.1 200") and not buf.startswith(b"HTTP/1.0 200"):
            sys.stderr.write(f"tailscale-proxy: CONNECT failed: {buf[:200]!r}\n")
            sys.exit(1)

        # Forward bytes both ways
        sock.setblocking(False)
        # stdin/stdout as binary, non-blocking via select on fd 0
        import os as _os
        stdin_fd = sys.stdin.buffer.fileno()
        stdout = sys.stdout.buffer
        _os.set_blocking(stdin_fd, False)

        while True:
            r, _, _ = select.select([sock, stdin_fd], [], [], 60)
            if sock in r:
                data = sock.recv(16384)
                if not data:
                    break
                stdout.write(data)
                stdout.flush()
            if stdin_fd in r:
                data = _os.read(stdin_fd, 16384)
                if not data:
                    break
                sock.sendall(data)
    finally:
        try:
            sock.close()
        except OSError:
            pass


if __name__ == "__main__":
    main()
