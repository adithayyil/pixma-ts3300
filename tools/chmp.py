#!/usr/bin/env python3
"""Read-only CHMP/IVEC client. See docs/protocols/chmp.md.

usage: chmp.py PRINTER_IP OUT_DIR COMMAND.xml [COMMAND.xml ...]
"""

import os
import re
import socket
import sys

PATH = "/canon/ij/command2/port1"
READ_ONLY = {"GetStatus", "GetCapability", "GetConfiguration", "GetJobIDList"}


def read_response(sock: socket.socket) -> tuple[bytes, bytes]:
    data = b""
    while b"\r\n\r\n" not in data:
        chunk = sock.recv(4096)
        if not chunk:
            break
        data += chunk
    head, _, body = data.partition(b"\r\n\r\n")
    headers = head.decode("latin1").lower()
    if m := re.search(r"content-length:\s*(\d+)", headers):
        while len(body) < int(m.group(1)):
            body += sock.recv(4096)
    elif "chunked" in headers:
        while not body.endswith(b"0\r\n\r\n"):
            chunk = sock.recv(4096)
            if not chunk:
                break
            body += chunk
        body = dechunk(body)
    return head, body


def dechunk(data: bytes) -> bytes:
    out = b""
    while data:
        size_line, _, data = data.partition(b"\r\n")
        size = int(size_line.split(b";")[0], 16)
        if size == 0:
            break
        out += data[:size]
        data = data[size + 2 :]
    return out


def query(host: str, command: bytes) -> tuple[str, str, bytes]:
    with socket.create_connection((host, 80), timeout=25) as sock:
        sock.sendall(
            b"POST %s HTTP/1.1\r\n"
            b"Content-Length: %d\r\n"
            b"X-CHMP-Timeout: 20\r\n"
            b"Connection: Keep-Alive\r\n"
            b"Content-Type: application/octet-stream\r\n"
            b"Host: %s\r\n"
            b"X-CHMP-Version: 1.0.0\r\n\r\n" % (PATH.encode(), len(command), host.encode())
            + command
        )
        post_head, _ = read_response(sock)
        sock.sendall(
            b"GET %s HTTP/1.1\r\n"
            b"Connection: Keep-Alive\r\n"
            b"Content-Type: application/octet-stream\r\n"
            b"Host: %s\r\n"
            b"X-CHMP-Version: 1.0.0\r\n\r\n" % (PATH.encode(), host.encode())
        )
        get_head, body = read_response(sock)
    status = lambda h: h.split(b"\r\n")[0].decode("latin1")  # noqa: E731
    return status(post_head), status(get_head), body


def main() -> int:
    if len(sys.argv) < 4:
        print(__doc__.strip().splitlines()[-1], file=sys.stderr)
        return 2
    host, out_dir, files = sys.argv[1], sys.argv[2], sys.argv[3:]
    os.makedirs(out_dir, exist_ok=True)
    for path in sorted(files):
        command = open(path, "rb").read().strip()
        op = re.search(rb"<ivec:operation>(\w+)</ivec:operation>", command)
        if not op or op.group(1).decode() not in READ_ONLY:
            print(f"refusing {path}: not a read-only operation", file=sys.stderr)
            continue
        name = os.path.splitext(os.path.basename(path))[0]
        post, get, body = query(host, command)
        with open(os.path.join(out_dir, name + ".xml"), "wb") as f:
            f.write(body.replace(b"><", b">\n<") + b"\n")
        print(f"{name}: POST {post} | GET {get} | {len(body)} bytes")
    return 0


if __name__ == "__main__":
    sys.exit(main())
