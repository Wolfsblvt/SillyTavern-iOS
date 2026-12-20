"""Lets the UI tests fold, unfold and turn the iPhone Duo simulator, which neither XCTest nor simctl can.

Usage: pose.py <simulator udid> <port>

A UI test runs inside the simulator, where it can't post the event Xcode's hinge control posts. So it asks this
small server on the Mac, for example http://127.0.0.1:8141/?hinge=180&held=portrait, and gets its answer once the
event is sent. The displays follow a few seconds later. /?photo answers with a picture of the display in use, as
XCTest's own pictures show the outer one only. Runs only while the tests do (scripts/ci-ios.sh).
"""
import platform
import subprocess
import sys
import tempfile
import time
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

HELD = ("portrait", "landscape-left", "landscape-right")
# simctl's names for displays. The numbers differ between Xcode versions.
DISPLAYS = ("internal", "external", "0", "1", "2", "3")


def build() -> str:
    binary = Path(tempfile.mkdtemp()) / "hinge"
    subprocess.run(["xcrun", "-sdk", "iphonesimulator", "clang", "-arch", platform.machine(),
                    "-mios-simulator-version-min=18.0", "-O2", "-o", str(binary), str(Path(__file__).with_name("hinge.c")),
                    "-framework", "IOKit", "-framework", "CoreFoundation"], check=True)
    subprocess.run(["codesign", "-f", "-s", "-", str(binary)], check=True)
    return str(binary)


class Pose(BaseHTTPRequestHandler):
    device = ""
    hinge = ""
    angle = 0

    def do_GET(self) -> None:
        wanted = {name: values[0] for name, values in parse_qs(urlparse(self.path).query, keep_blank_values=True).items()}
        answer = b"ok"
        try:
            if held := wanted.get("held"):
                if held not in HELD:
                    raise ValueError(f"held is one of {', '.join(HELD)}")
                self.post("orient", held)
            if (hinge := wanted.get("hinge")) is not None and int(hinge) != Pose.angle:
                self.post("angle", str(Pose.angle), str(int(hinge)))
                Pose.angle = int(hinge)
            if "photo" in wanted:
                answer = self.photo()
            status = 200
        except (ValueError, OSError, subprocess.SubprocessError) as error:
            status, answer = 500, str(error).encode()
            print("Problem:", error, flush=True)
        self.send_response(status)
        self.end_headers()
        self.wfile.write(answer)

    def photo(self) -> bytes:
        """The display that is switched off gives no picture, or one flat colour that makes a tiny file."""
        with tempfile.TemporaryDirectory() as folder:
            files = {display: Path(folder) / f"{display}.png" for display in DISPLAYS}
            asked = [subprocess.Popen(["xcrun", "simctl", "io", Pose.device, "screenshot", f"--display={display}", str(file)],
                                      stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) for display, file in files.items()]
            # Asking for a display that isn't there can hang, so all are asked at once and not waited for long.
            ends = time.monotonic() + 12
            for asking in asked:
                try:
                    asking.wait(max(0, ends - time.monotonic()))
                except subprocess.TimeoutExpired:
                    asking.kill()
            pictures = {display: file.read_bytes() for display, file in files.items() if file.exists()}
        print("Pictures:", {display: len(picture) for display, picture in pictures.items()}, flush=True)
        if not pictures:
            raise ValueError("simctl took no picture of any display")
        return max(pictures.values(), key=len)

    def post(self, *arguments: str) -> None:
        subprocess.run(["xcrun", "simctl", "spawn", Pose.device, Pose.hinge, *arguments], check=True, timeout=60)


if __name__ == "__main__":
    Pose.device = sys.argv[1]
    Pose.hinge = build()
    print("The Duo can be folded, unfolded and turned", flush=True)
    HTTPServer(("127.0.0.1", int(sys.argv[2])), Pose).serve_forever()
