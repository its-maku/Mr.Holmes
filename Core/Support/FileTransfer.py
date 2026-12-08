# Hardened local file transfer: loopback-only, unguessable token, single-file allowlist.
import os
import secrets
import threading
import urllib.parse
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from time import sleep
import pyqrcode
from Core.Support import Font, Language

filename = Language.Translation.Get_Language()

class _TransferHandler(BaseHTTPRequestHandler):
    allowed_name = None
    token = None
    base_dir = None

    def do_GET(self):
        parsed = urllib.parse.urlparse(self.path)
        if parsed.path != "/" + self.token + "/" + urllib.parse.quote(self.allowed_name):
            self.send_error(404)
            return
        target = (self.base_dir / self.allowed_name).resolve()
        if target.parent != self.base_dir.resolve() or not target.is_file():
            self.send_error(404)
            return
        data = target.read_bytes()
        self.send_response(200)
        self.send_header("Content-Type", "application/octet-stream")
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Content-Disposition", 'attachment; filename="' + self.allowed_name.replace('"','') + '"')
        self.end_headers()
        self.wfile.write(data)

    def log_message(self, fmt, *args):
        return

class Transfer:
    @staticmethod
    def File(report, name, extension):
        source = Path(report).resolve()
        if not source.is_file():
            print(Font.Color.RED + "\n[!]" + Font.Color.WHITE + "FILE DOES NOT EXIST")
            return
        transfer_dir = Path("Transfer").resolve()
        transfer_dir.mkdir(parents=True, exist_ok=True)
        safe_name = Path(str(name) + str(extension)).name
        if safe_name in ("", ".", "..") or any(c in safe_name for c in ("/", "\\", "\r", "\n")):
            print("Invalid filename")
            return
        destination = transfer_dir / safe_name
        token = secrets.token_urlsafe(32)
        try:
            import shutil
            shutil.copyfile(source, destination)
            _TransferHandler.allowed_name = safe_name
            _TransferHandler.token = token
            _TransferHandler.base_dir = transfer_dir
            server = ThreadingHTTPServer(("127.0.0.1", 0), _TransferHandler)
            server.daemon_threads = True
            thread = threading.Thread(target=server.serve_forever, daemon=True)
            thread.start()
            port = server.server_address[1]
            link = f"http://127.0.0.1:{port}/{token}/{urllib.parse.quote(safe_name)}"
            Path("QRCodes").mkdir(exist_ok=True)
            qr_path = Path("QRCodes/QR.png")
            pyqrcode.create(link).png(str(qr_path), scale=6)
            print(Font.Color.GREEN + "\n[+]" + Font.Color.WHITE + "Private local download link:")
            print(Font.Color.BLUE + link + Font.Color.WHITE)
            input("Press Enter to stop file sharing...")
        finally:
            try: server.shutdown()
            except Exception: pass
            try: server.server_close()
            except Exception: pass
            for p in (destination, Path("QRCodes/QR.png")):
                try: p.unlink()
                except OSError: pass
