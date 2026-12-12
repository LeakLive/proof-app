"""Axis Hub: runs on Kayden's mini PC. Axis app sends one safe action,
the hub does it on the real device and answers with what happened.
LAN only in practice, hub code required, whitelist actions only.

Back end routes wired for real:
- Lights through the LED daemon on 127.0.0.1:8793 (power, color,
  brightness, scenes) and ambient sync on 127.0.0.1:8794.
- Radar through Ward Radar on 127.0.0.1:8767 (/api/state).
- PC screenshot returns a JPEG to the phone, not just a saved file.
"""
import base64
import hmac
import io
import json
import os
import platform
import socket
import subprocess
import time
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

BASE = os.path.dirname(os.path.abspath(__file__))
CODE_FILE = os.path.join(BASE, "hub_code.txt")
START = time.time()
LED = "http://127.0.0.1:8793"
AMBIENT = "http://127.0.0.1:8794"
RADAR = "http://127.0.0.1:8767"


def hub_code():
    if os.path.exists(CODE_FILE):
        return open(CODE_FILE).read().strip()
    code = str(int(time.time()) % 900000 + 100000)
    open(CODE_FILE, "w").write(code)
    return code


def tcp(host, port, timeout=1.5):
    try:
        with socket.create_connection((host, port), timeout=timeout):
            return True
    except OSError:
        return False


def run(cmd, timeout=10):
    try:
        out = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout, shell=True)
        return (out.stdout or out.stderr or "").strip()[:800]
    except Exception as e:
        return str(e)


def get_json(url, timeout=6):
    with urllib.request.urlopen(url, timeout=timeout) as r:
        return json.loads(r.read().decode())


def post_json(url, payload, timeout=6):
    req = urllib.request.Request(
        url, data=json.dumps(payload).encode(),
        headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.loads(r.read().decode())


def clamp(v, lo, hi, default):
    try:
        return max(lo, min(hi, int(v)))
    except (TypeError, ValueError):
        return default


def lights_status():
    try:
        strip = get_json(LED + "/status")
    except Exception:
        return {"message": "Lights did not answer. The LED program on the mini PC is not running.",
                "lights_connected": False}
    ambient_on = None
    try:
        ambient_on = bool(get_json(AMBIENT + "/api/state")["settings"]["enabled"])
    except Exception:
        pass
    connected = bool(strip.get("connected"))
    if connected:
        msg = "Lights connected to the strip."
        if ambient_on is True:
            msg += " Ambient sync is on."
        elif ambient_on is False:
            msg += " Ambient sync is off."
    else:
        msg = "LED program is up, but the strip is not connected right now."
    return {"message": msg, "lights_connected": connected, "ambient_on": ambient_on}


def lights_scene(scene):
    scenes = {
        "ambient": ("Ambient on. The strip follows the TV picture.", None, None, True),
        "calm": ("Calm scene set. Warm light at 35.", (255, 180, 90), 35, False),
        "focus": ("Focus scene set. Clean light at 80.", (180, 210, 255), 80, False),
        "off": ("Lights off.", None, None, False),
    }
    if scene not in scenes:
        return {"message": "Unknown scene."}
    msg, color, brightness, ambient = scenes[scene]
    try:
        post_json(AMBIENT + "/api/settings", {"enabled": ambient})
    except Exception:
        pass
    try:
        if scene == "off":
            get_json(LED + "/power?on=0")
        else:
            get_json(LED + "/power?on=1")
            if color:
                get_json(f"{LED}/color?r={color[0]}&g={color[1]}&b={color[2]}")
            if brightness is not None:
                get_json(f"{LED}/brightness?v={brightness}")
    except Exception:
        return {"message": "Lights did not answer. The LED program on the mini PC is not running.",
                "lights_connected": False}
    return {"message": msg, "lights_connected": True, "ambient_on": ambient,
            "brightness": brightness}


def radar_status():
    try:
        state = get_json(RADAR + "/api/state", timeout=8)
    except Exception:
        return {"message": "Radar did not answer. The Ward Radar program on the mini PC is not running."}
    devices = state.get("devices", [])
    awake = [d.get("label", "?") for d in devices if d.get("awake")]
    unknown = state.get("unknown_count", 0)
    guard = str(state.get("guard_time", ""))[11:16]
    msg = f"Radar checked {guard}. Awake: {', '.join(awake) if awake else 'nothing yet'}."
    msg += f" Unknown devices: {unknown}."
    return {"message": msg, "radar_awake": awake, "radar_unknown": unknown,
            "radar_time": guard}


def screenshot_payload(image, label):
    image = image.convert("RGB")
    if image.width > 900:
        image = image.resize((900, int(image.height * 900 / image.width)))
    buf = io.BytesIO()
    image.save(buf, format="JPEG", quality=70)
    return {"message": f"{label} screenshot, live from the device.",
            "image_jpeg_base64": base64.b64encode(buf.getvalue()).decode()}


def action(name, params):
    if name == "pc_status":
        up = int(time.time() - START)
        extra = ""
        try:
            import psutil
            extra = (f" CPU {psutil.cpu_percent(interval=0.3):.0f}%, "
                     f"memory {psutil.virtual_memory().percent:.0f}% used.")
        except Exception:
            pass
        return {"message": f"Mini PC online. {platform.system()} {platform.release()}. "
                           f"Hub up {up // 60} min. "
                           f"Ollama {'answering' if tcp('127.0.0.1', 11434) else 'not answering'}."
                           + extra}
    if name == "pc_screenshot":
        try:
            from PIL import ImageGrab
            return screenshot_payload(ImageGrab.grab(), "Mini PC")
        except Exception as e:
            return {"message": f"Screenshot failed: {e}"}
    if name == "a16_screenshot":
        path = os.path.join(BASE, "a16-screen.png")
        out = run(f'adb -s 10.0.0.89:5555 exec-out screencap -p > "{path}" && echo saved', 15)
        if "saved" in out and os.path.exists(path) and os.path.getsize(path) > 0:
            try:
                from PIL import Image
                return screenshot_payload(Image.open(path), "A16")
            except Exception:
                return {"message": "A16 screenshot saved on the PC as a16-screen.png."}
        return {"message": f"A16 did not answer over ADB. Wireless debugging must be on. {out}"}
    if name == "a16_wake":
        out = run("adb -s 10.0.0.89:5555 shell input keyevent 224 && echo woke", 10)
        return {"message": "A16 wake sent." if "woke" in out else
                f"A16 did not answer over ADB. Wireless debugging must be on. {out}"}
    if name == "tv_power":
        return {"message": "TV is " + ("answering on the network. Power control needs the SmartCast pairing step first."
                                       if tcp("10.0.0.10", 7345) else "not answering. It may be off or asleep.")}
    if name == "ps4_status":
        alive = any(tcp("10.0.0.160", p) for p in (2121, 9020, 9090))
        return {"message": "PS4 answering. GoldHEN or nexHEN services are up." if alive else
                "PS4 not answering on its services. It may be off, asleep, or GoldHEN is not loaded."}
    if name == "lights_status":
        return lights_status()
    if name == "lights_power":
        on = bool(params.get("on", True))
        try:
            if not on:
                post_json(AMBIENT + "/api/settings", {"enabled": False})
            get_json(f"{LED}/power?on={1 if on else 0}")
            return {"message": "Lights on." if on else "Lights off.",
                    "lights_connected": True, "ambient_on": False if not on else None}
        except Exception:
            return {"message": "Lights did not answer. The LED program on the mini PC is not running.",
                    "lights_connected": False}
    if name == "lights_brightness":
        v = clamp(params.get("value"), 0, 100, 55)
        try:
            get_json(LED + "/power?on=1")
            get_json(f"{LED}/brightness?v={v}")
            return {"message": f"Brightness set to {v}.", "lights_connected": True, "brightness": v}
        except Exception:
            return {"message": "Lights did not answer. The LED program on the mini PC is not running.",
                    "lights_connected": False}
    if name == "lights_color":
        r = clamp(params.get("r"), 0, 255, 255)
        g = clamp(params.get("g"), 0, 255, 255)
        b = clamp(params.get("b"), 0, 255, 255)
        label = str(params.get("label", "Color"))[:24]
        try:
            post_json(AMBIENT + "/api/settings", {"enabled": False})
            get_json(LED + "/power?on=1")
            get_json(f"{LED}/color?r={r}&g={g}&b={b}")
            return {"message": f"{label} set on the strip.", "lights_connected": True,
                    "ambient_on": False}
        except Exception:
            return {"message": "Lights did not answer. The LED program on the mini PC is not running.",
                    "lights_connected": False}
    if name == "lights_scene":
        return lights_scene(str(params.get("scene", "")).lower())
    if name == "radar_status":
        return radar_status()
    return {"message": "Unknown action."}


class Handler(BaseHTTPRequestHandler):
    def log_message(self, *args):
        pass

    def do_POST(self):
        if self.path != "/action":
            return self.send_json(404, {"message": "Not found."})
        if not hmac.compare_digest(self.headers.get("X-Axis-Code", ""), hub_code()):
            return self.send_json(401, {"message": "Wrong hub code. Check the code in Axis, Devices, Control."})
        length = min(int(self.headers.get("Content-Length", 0) or 0), 65536)
        try:
            body = json.loads(self.rfile.read(length) or b"{}")
        except Exception:
            body = {}
        params = body.get("params") if isinstance(body.get("params"), dict) else {}
        self.send_json(200, action(str(body.get("action", "")), params))

    def send_json(self, status, payload):
        data = json.dumps(payload).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)


if __name__ == "__main__":
    print("Axis Hub running on port 8766")
    print("Your hub code:", hub_code())
    print("Put that code in Axis, Devices, Control, Hub code.")
    ThreadingHTTPServer(("0.0.0.0", 8766), Handler).serve_forever()
