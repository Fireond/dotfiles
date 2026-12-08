#!/usr/bin/env python3
"""Relay package downloads through a temporary, authenticated SSH forward."""

import base64
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
import hmac
import os
import secrets
import select
import shlex
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
from urllib.parse import unquote, urlsplit
from urllib.request import getproxies


PACKAGE_DOMAINS = (
    "github.com",
    "githubusercontent.com",
    "anaconda.org",
    "npmjs.org",
    "pythonhosted.org",
    "pypi.org",
    "luarocks.org",
    "rocks-binaries.github.io",
    "binstar-cio-packages-prod.s3.amazonaws.com",
)


def progress(message):
    print(f"[{time.strftime('%H:%M:%S')}] dot/ssh: {message}", file=sys.stderr, flush=True)


def watch_downloads(server, stop, target):
    previous = 0
    while not stop.wait(15):
        with server.stats_lock:
            downloaded = server.download_bytes
        if downloaded > previous:
            progress(f"{target}: {downloaded / (1024 * 1024):.1f} MiB relayed so far.")
        else:
            progress(f"{target}: deployment still running. No new package traffic in the last 15s.")
        previous = downloaded


def proxy_auth(user, password):
    value = f"{user}:{password}".encode()
    return "Basic " + base64.b64encode(value).decode()


def open_peer(hostname, upstream):
    if upstream is None:
        return socket.create_connection((hostname, 443), timeout=15)
    peer = socket.create_connection((upstream.hostname, upstream.port or 80), timeout=15)
    try:
        authority = f"{hostname}:443"
        headers = [f"CONNECT {authority} HTTP/1.1", f"Host: {authority}"]
        if upstream.username is not None:
            auth = proxy_auth(unquote(upstream.username), unquote(upstream.password or ""))
            headers.append(f"Proxy-Authorization: {auth}")
        peer.sendall(("\r\n".join(headers) + "\r\n\r\n").encode("ascii"))
        reply = bytearray()
        while not reply.endswith(b"\r\n\r\n"):
            byte = peer.recv(1)
            if not byte or len(reply) >= 16384:
                raise OSError("Incomplete reply from local proxy")
            reply.extend(byte)
        status = reply.split(b" ", 2)[1:2]
        if status != [b"200"]:
            raise OSError("The local proxy rejected the connection")
        return peer
    except BaseException:
        peer.close()
        raise


class PackageProxy(BaseHTTPRequestHandler):
    def do_CONNECT(self):
        expected = proxy_auth("dot", self.server.token)
        supplied = self.headers.get("Proxy-Authorization", "").encode("latin1")
        if not hmac.compare_digest(supplied, expected.encode("ascii")):
            self.send_response_only(407)
            self.send_header("Proxy-Authenticate", 'Basic realm="dotfiles"')
            self.end_headers()
            return

        hostname, _, port = self.path.lower().rpartition(":")
        if port != "443" or not any(
            hostname == domain or hostname.endswith("." + domain) for domain in PACKAGE_DOMAINS
        ):
            print(f"dot: download host not allowed: {hostname}", file=sys.stderr, flush=True)
            self.send_error(403)
            return

        try:
            peer = open_peer(hostname, self.server.upstream)
        except OSError as exc:
            print(f"dot: local connection to {hostname} failed: {exc}", file=sys.stderr, flush=True)
            self.send_error(502)
            return
        with peer:
            client = self.connection
            self.send_response_only(200, "Connection Established")
            self.end_headers()
            peer.settimeout(60)
            client.settimeout(60)
            try:
                readers = {client, peer}
                while readers:
                    ready, _, _ = select.select(readers, [], [], 120)
                    if not ready:
                        return
                    for reader in ready:
                        writer = peer if reader is client else client
                        chunk = reader.recv(65536)
                        if not chunk:
                            readers.remove(reader)
                            writer.shutdown(socket.SHUT_WR)
                            continue
                        writer.sendall(chunk)
                        if reader is peer:
                            with self.server.stats_lock:
                                self.server.download_bytes += len(chunk)
            except OSError:
                return

    def log_message(self, *_args):
        pass


def run(target, remote_script):
    upstream_url = getproxies().get("https") or getproxies().get("all")
    upstream = urlsplit(upstream_url) if upstream_url else None
    if upstream and (upstream.scheme != "http" or not upstream.hostname):
        raise SystemExit("dot: use an HTTP CONNECT proxy in the local HTTPS_PROXY setting")
    ssh = ["ssh"]
    if config := os.environ.get("DOT_SSH_CONFIG"):
        ssh.extend(["-F", config])

    started = time.monotonic()
    with tempfile.TemporaryDirectory(prefix="dot-ssh-", dir="/tmp") as directory:
        control = directory + "/control"
        with ThreadingHTTPServer(("127.0.0.1", 0), PackageProxy) as server:
            server.daemon_threads = True
            server.token = secrets.token_hex(24)
            server.upstream = upstream
            server.stats_lock = threading.Lock()
            server.download_bytes = 0
            threading.Thread(target=server.serve_forever, daemon=True).start()
            ssh.extend(["-S", control, "-o", "ConnectTimeout=8"])
            progress(f"Opening SSH connection to {target}.")
            try:
                subprocess.run(
                    [*ssh, "-M", "-o", "ControlPersist=no", "-Nf", "--", target],
                    stdin=subprocess.DEVNULL,
                    check=True,
                )
            except subprocess.CalledProcessError as exc:
                progress(f"Could not establish the SSH connection to {target} (exit {exc.returncode}).")
                return exc.returncode
            try:
                progress(f"SSH connected to {target}. Requesting the package-download tunnel.")
                port = subprocess.check_output(
                    [*ssh, "-O", "forward", "-R", f"127.0.0.1:0:127.0.0.1:{server.server_port}", "--", target],
                    stdin=subprocess.DEVNULL, text=True,
                ).strip()
                if not port.isdigit():
                    raise SystemExit("dot: SSH did not return the forwarded port")
                setup = (
                    "IFS= read -r dot_proxy_token || exit 1; "
                    f'proxy="http://dot:$dot_proxy_token@127.0.0.1:{port}"; '
                    'export HTTPS_PROXY="$proxy" https_proxy="$proxy" '
                    'HTTP_PROXY="$proxy" http_proxy="$proxy" '
                    'ALL_PROXY="$proxy" all_proxy="$proxy" '
                    'npm_config_proxy="$proxy" npm_config_https_proxy="$proxy" '
                    "NO_PROXY=localhost,127.0.0.1 no_proxy=localhost,127.0.0.1; "
                    'git_count=${GIT_CONFIG_COUNT:-0}; '
                    '[[ $git_count =~ ^[0-9]+$ ]] || git_count=0; '
                    'export "GIT_CONFIG_KEY_$git_count=http.proxy" "GIT_CONFIG_VALUE_$git_count=$proxy"; '
                    'git_count=$((git_count+1)); '
                    'export "GIT_CONFIG_KEY_$git_count=http.proxyAuthMethod" "GIT_CONFIG_VALUE_$git_count=basic"; '
                    'export GIT_CONFIG_COUNT=$((git_count+1)); '
                    "unset dot_proxy_token proxy git_count; "
                )
                remote = "bash -c " + shlex.quote(setup + remote_script)
                progress(f"Tunnel ready. Sending the archive to {target} and relaying package downloads.")
                stop = threading.Event()
                watcher = threading.Thread(target=watch_downloads, args=(server, stop, target), daemon=True)
                watcher.start()
                try:
                    with subprocess.Popen(
                        [*ssh, "-T", "--", target, remote], stdin=subprocess.PIPE, bufsize=0
                    ) as process:
                        try:
                            process.stdin.write((server.token + "\n").encode())
                            shutil.copyfileobj(sys.stdin.buffer, process.stdin)
                        except BrokenPipeError:
                            pass
                        finally:
                            process.stdin.close()
                        result = process.wait()
                finally:
                    stop.set()
                    watcher.join()
                elapsed = time.monotonic() - started
                progress(f"Relayed {server.download_bytes / (1024 * 1024):.1f} MiB in {elapsed:.0f}s.")
                return result
            except subprocess.CalledProcessError as exc:
                progress(f"Could not establish the package-download tunnel (exit {exc.returncode}).")
                return exc.returncode
            finally:
                subprocess.run(
                    [*ssh, "-O", "exit", "--", target],
                    stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                    check=False,
                )
                server.shutdown()


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("Usage: local-download.py SSH_HOST REMOTE_COMMAND")
    sys.exit(run(sys.argv[1], sys.argv[2]))
