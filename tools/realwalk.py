#!/usr/bin/env python3
"""Real-key walking driver for UNDERTALE: OVERWRITE (pass 13).

Drives the exported macOS build with the real keyboard (tools/keytool sends OS
key events) and the real window (tools/win + screencapture). The game is started
with `-- --trace-rooms`; it then appends its real room id and player position to
user://walk_trace.log. The driver reads that file as feedback: it steers with
short key bursts, checks the position after each burst, and if the player does
not move for 3 s it backs off, turns, presses Z, retries and logs what happened.
Rooms are solved with a 4 px grid BFS over the room blockers.

Per room: one screenshot. Per transition: three screenshots.
"""
import json, os, subprocess, sys, time

KEY = {"left": "123", "right": "124", "down": "125", "up": "126",
       "z": "6", "x": "7", "enter": "36", "esc": "53"}
SPEED = 118.0
DIRS = [("left", -1, 0), ("right", 1, 0), ("up", 0, -1), ("down", 0, 1)]


class Driver:
    def __init__(self, dump_path, out_dir):
        self.data = json.load(open(dump_path))
        self.order = self.data["order"]
        self.rooms = self.data["rooms"]
        self.out = out_dir
        os.makedirs(os.path.join(out_dir, "trans"), exist_ok=True)
        self.pid = self.wid = None
        self.logf = open(os.path.join(out_dir, "walk.log"), "a")
        self.trace = os.path.expanduser("~/Library/Application Support/Godot/app_userdata/UNDERTALE- OVERWRITE/walk_trace.log")

    def log(self, msg):
        line = "[%7.2f] %s" % (time.time() - self.t0, msg)
        print(line, flush=True)
        self.logf.write(line + "\n"); self.logf.flush()

    # ------------------------------------------------------------------ window
    def find_window(self):
        for _ in range(40):
            r = subprocess.run(["/tmp/tools/win", "list"], capture_output=True, text=True).stdout
            for ln in r.splitlines():
                if "UNDERTALE: OVERWRITE" in ln and "(DEBUG)" not in ln:
                    p = ln.split(); self.pid, self.wid = p[0], p[1]
                    return True
            time.sleep(0.25)
        return False

    def raise_win(self):
        subprocess.run(["/tmp/tools/win", "raise", self.pid], capture_output=True)
        time.sleep(0.09)

    def hold(self, key, ms):
        self.raise_win()
        subprocess.run(["/tmp/tools/keytool", "key", KEY[key], str(int(ms))], capture_output=True)

    def tap(self, key, ms=70):
        self.raise_win()
        subprocess.run(["/tmp/tools/keytool", "key", KEY[key], str(ms)], capture_output=True)

    def shot(self, path):
        subprocess.run(["screencapture", "-x", "-o", "-l", self.wid, path], capture_output=True)

    # ------------------------------------------------------------ game feedback
    def trace_lines(self):
        try:
            return [l.strip() for l in open(self.trace) if l.strip()]
        except Exception:
            return []

    def pos(self):
        for ln in reversed(self.trace_lines()):
            if ln.startswith("P "):
                p = ln.split()
                try:
                    return float(p[1]), float(p[2])
                except Exception:
                    return None
        return None

    def room(self):
        for ln in reversed(self.trace_lines()):
            if not ln.startswith("P "):
                return ln
        return None

    def wait_room(self, rid, timeout=5.0):
        t = time.time()
        while time.time() - t < timeout:
            if self.room() == rid:
                return True
            time.sleep(0.12)
        return False

    # -------------------------------------------------------------- pathfinding
    def path(self, rid, start, goal, rx=10, ry=12):
        room = self.rooms[rid]
        G = 4; W, H = 640 // G, 480 // G

        def free(x, y):
            px, py = x * G + G / 2.0, y * G + G / 2.0
            if px < 8 or py < 8 or px > 632 or py > 472:
                return False
            for b in room["blockers"]:
                bx, by, bw, bh = b
                if px > bx - rx and px < bx + bw + rx and py > by - ry and py < by + bh + ry:
                    return False
            # NPC bodies: the game adds a solid box on the lower body (overworld.gd).
            for n in room.get("npcs", []):
                w, h = float(n["size"][0]), float(n["size"][1])
                rw = min(40.0, max(18.0, w * 0.35)) / 2.0 + rx * 0.5
                rh = min(68.0, max(16.0, h * 0.6)) / 2.0 + ry * 0.4
                cy = n["y"] - h * 0.3
                if abs(px - n["x"]) < rw and abs(py - cy) < rh:
                    return False
            return True

        def cell(p):
            return (min(W - 1, max(0, int(p[0] // G))), min(H - 1, max(0, int(p[1] // G))))

        s, g = cell(start), cell(goal)
        if not free(*g):
            best = None
            for rad in range(1, 10):
                for dx in range(-rad, rad + 1):
                    for dy in range(-rad, rad + 1):
                        c = (g[0] + dx, g[1] + dy)
                        if 0 <= c[0] < W and 0 <= c[1] < H and free(*c) and best is None:
                            best = c
                if best:
                    break
            if not best:
                return None
            g = best
        from collections import deque
        prev = {s: None}; dq = deque([s])
        while dq:
            c = dq.popleft()
            if c == g:
                break
            for _, dx, dy in DIRS:
                n = (c[0] + dx, c[1] + dy)
                if 0 <= n[0] < W and 0 <= n[1] < H and n not in prev and free(*n):
                    prev[n] = c; dq.append(n)
        if g not in prev:
            return None
        cells = []; c = g
        while c is not None:
            cells.append(c); c = prev[c]
        cells.reverse()
        runs = []
        for a, b in zip(cells, cells[1:]):
            mv = (b[0] - a[0], b[1] - a[1])
            if runs and runs[-1][0] == mv:
                runs[-1] = (mv, runs[-1][1] + 1)
            else:
                runs.append((mv, 1))
        cur = [float(start[0]), float(start[1])]; pts = []
        for (dx, dy), n in runs:
            dist = n * G
            cur[0] += dx * dist; cur[1] += dy * dist
            pts.append((cur[0], cur[1]))
        return pts

    # ------------------------------------------------------- closed-loop walking
    def steer(self, target, rid, tol=6.0, timeout=14.0):
        t0 = time.time(); stall = 0.0; last = self.pos(); recov = 0
        while time.time() - t0 < timeout:
            if self.room() != rid:
                return False
            p = self.pos()
            if p is None:
                time.sleep(0.15); continue
            dx, dy = target[0] - p[0], target[1] - p[1]
            if abs(dx) <= tol and abs(dy) <= tol:
                return True
            if abs(dx) >= abs(dy):
                key, d = ("right" if dx > 0 else "left"), dx
                other = ("down" if dy > 0 else "up", dy) if abs(dy) > tol else None
            else:
                key, d = ("down" if dy > 0 else "up"), dy
                other = ("right" if dx > 0 else "left", dx) if abs(dx) > tol else None
            burst = max(110, min(460, abs(d) / SPEED * 1000.0 * 0.85))
            self.hold(key, burst)
            time.sleep(0.11)
            p2 = self.pos()
            moved = 999.0 if (p2 is None) else abs(p2[0] - p[0]) + abs(p2[1] - p[1])
            if moved < 1.2:
                stall += burst / 1000.0
            else:
                stall = max(0.0, stall - 0.2)
            if stall >= 3.0:
                recov += 1
                self.log("watchdog: no movement for 3s at %s in %s (target %s); press Z / back off / turn, retry #%d" % (str(p), rid, str(target), recov))
                # 1) A dialog box freezes the player: advance it with real Z presses.
                freed = False
                for _ in range(7):
                    self.tap("z"); time.sleep(0.45)
                    p3 = self.pos()
                    if p3 is not None and (abs(p3[0] - p[0]) + abs(p3[1] - p[1]) > 1.5):
                        freed = True; break
                if not freed:
                    # 2) Back off, turn, press Z again, then retry the path.
                    self.hold("left" if key in ("right", "left") else "up", 260)
                    time.sleep(0.15); self.tap("z"); time.sleep(0.5)
                    back = {"left": "right", "right": "left", "up": "down", "down": "up"}[key]
                    self.hold(back, 260); time.sleep(0.15)
                    self.tap("z"); time.sleep(0.45)
                    if recov >= 2 and self.room() == rid:
                        # 3) Still frozen: a battle is probably open; spare it with real keys.
                        self.log("watchdog: still frozen in %s, trying battle spare sequence" % rid)
                        self.spare_battle()
                        recov = 0
                stall = 0.0
        return False

    def goto(self, target, rid, tol=6.0, timeout=18.0):
        p = self.pos()
        if p is None:
            time.sleep(0.4); p = self.pos()
        if p is None:
            return self.steer(target, rid, tol, timeout)
        pts = self.path(rid, p, target)
        if pts is None:
            return self.steer(target, rid, tol, timeout)
        t0 = time.time()
        for pt in pts:
            left = timeout - (time.time() - t0)
            if left <= 1.0 or not self.steer(pt, rid, tol, left):
                return False
        return True

    def follow(self, rid, pts, tol=6.0):
        for pt in pts:
            if not self.steer(pt, rid, tol):
                self.log("FAILED to reach waypoint %s in %s at %s" % (str(pt), rid, str(self.pos())))
                return False
        return True

    # ---------------------------------------------------------------- sequences
    def dialogs(self, n=10, gap=0.55):
        for _ in range(n):
            self.tap("z"); time.sleep(gap)

    def spare_battle(self):
        time.sleep(0.4)
        self.tap("z"); time.sleep(0.55)
        self.tap("right"); time.sleep(0.25)
        self.tap("z"); time.sleep(0.55)
        self.tap("down"); time.sleep(0.2); self.tap("down"); time.sleep(0.2)
        self.tap("z"); time.sleep(1.3)
        self.tap("z"); time.sleep(0.9)
        self.tap("right"); time.sleep(0.2); self.tap("right"); time.sleep(0.2); self.tap("right"); time.sleep(0.2)
        self.tap("z"); time.sleep(0.7)
        self.tap("down"); time.sleep(0.25)
        self.tap("z"); time.sleep(1.3)
        self.dialogs(8, 0.45)

    # ------------------------------------------------------------------- rooms
    def special(self, rid):
        visited = []
        if rid == "snowdin":
            self.dialogs(2, 0.6)
            for p in [(104, 320), (560, 360)]:
                visited.append(p)
                if not self.goto(p, rid): break
                time.sleep(0.3); self.tap("z"); time.sleep(0.6); self.dialogs(4, 0.55)
        elif rid == "waterfall":
            for p in [(320, 250), (84, 300), (566, 296)]:
                visited.append(p)
                if not self.goto(p, rid): break
                time.sleep(0.3); self.tap("z"); time.sleep(0.6); self.dialogs(4, 0.55)
        elif rid == "hotland":
            self.dialogs(2, 0.6)
            self.goto((360, 340), rid); time.sleep(0.3)
            self.tap("z"); time.sleep(0.8)
            self.spare_battle()
            self.dialogs(4, 0.5)
            self.goto((376, 404), rid); time.sleep(0.3)
            self.tap("z"); time.sleep(0.7)
            for k in ["up", "up", "up", "right", "up", "right", "up", "up", "up", "up", "up", "z"]:
                self.tap(k, 60); time.sleep(0.13)
            time.sleep(0.6); self.dialogs(6, 0.55)
        elif rid == "ruins_toriel_home":
            self.goto((505, 282), rid); time.sleep(0.3)
            self.tap("z"); time.sleep(0.7); self.dialogs(14, 0.55)
        elif rid == "corridor":
            self.goto((352, 340), rid); time.sleep(0.3)
            self.tap("z"); time.sleep(0.7); self.dialogs(22, 0.55)

    def chapter_plates(self):
        rid = "ruins_entry"
        for p in [(140, 390), (500, 390), (320, 430)]:
            ok = self.goto(p, rid, tol=3.0)
            self.log("plate %s reached=%s pos=%s" % (str(p), ok, str(self.pos())))
            time.sleep(0.35)
            self.tap("z"); time.sleep(0.45)
        time.sleep(0.8)
        self.dialogs(4, 0.6)

    def go_exit(self, rid, nxt):
        room = self.rooms[rid]
        ex = next((e for e in room["exits"] if e["to"] == nxt), None)
        if ex is None:
            self.log("NO EXIT %s -> %s" % (rid, nxt)); return False
        goal = (ex["x"] + ex["w"] / 2.0, ex["y"] + ex["h"] / 2.0)
        # Aim near the exit centre, then push toward it.
        for attempt in range(3):
            start = self.pos() if attempt else tuple(room["spawn"])
            if start is None:
                start = tuple(room["spawn"])
            pts = self.path(rid, start, goal)
            if pts is None:
                self.log("NO PATH %s -> %s" % (rid, nxt)); return False
            if not self.follow(rid, pts, tol=5.0):
                break
            # Exit zones sit on the room edge; go to the exact centre and push in.
            self.steer(goal, rid, tol=2.0, timeout=4.0)
            push = "right" if ex["x"] + ex["w"] >= 600 else ("left" if ex["x"] <= 40 else ("down" if ex["y"] > 300 else "up"))
            t = os.path.join(self.out, "trans", "%02d_%s_to_%s" % (self.idx, rid, nxt))
            self.raise_win()
            p = subprocess.Popen(["/tmp/tools/keytool", "key", KEY[push], "700"])
            p.wait()
            for k in range(3):
                self.shot(t + "_%d.png" % k); time.sleep(0.12)
            ok = self.wait_room(nxt, 5.0)
            time.sleep(1.2)
            rs = os.path.join(self.out, "%02d_%s.png" % (self.idx + 1, nxt))
            self.shot(rs)
            if ok:
                return True
            self.log("watchdog: %s -> %s not entered (pos %s); back off, turn, press Z, retry #%d" % (rid, nxt, str(self.pos()), attempt + 1))
            self.tap("z"); time.sleep(0.5); self.tap("z"); time.sleep(0.5)
            self.hold("left" if push == "right" else "down", 320); time.sleep(0.2)
            self.tap("z"); time.sleep(0.45)
        self.log("FAILED transition %s -> %s at %s" % (rid, nxt, str(self.pos())))
        return False

    def run(self, from_idx=0, to_idx=None):
        self.t0 = time.time()
        if to_idx is None:
            to_idx = len(self.order) - 1
        if not self.find_window():
            self.log("window not found"); return 1
        self.log("window pid=%s wid=%s from=%d to=%d" % (self.pid, self.wid, from_idx, to_idx))
        self.raise_win()
        self.tap("enter"); time.sleep(2.4)
        self.dialogs(12, 0.7)
        time.sleep(0.6)
        self.shot(os.path.join(self.out, "00_ruins_entry.png"))
        self.idx = 0
        for idx in range(from_idx, to_idx):
            rid = self.order[idx]; nxt = self.order[idx + 1]
            self.idx = idx
            t0 = time.time()
            if idx == 0 and rid == "ruins_entry":
                self.chapter_plates()
            else:
                self.special(rid)
            ok = self.go_exit(rid, nxt)
            self.log("room %02d %s -> %s %s (%.1fs) pos=%s" % (idx, rid, nxt, "ok" if ok else "FAILED", time.time() - t0, str(self.pos())))
            if not ok:
                break
        self.log("DONE at %d rooms, %.1fs" % (to_idx, time.time() - self.t0))
        return 0


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--dump", default="/tmp/rooms13.json")
    ap.add_argument("--out", default="/tmp/walk13")
    ap.add_argument("--from", dest="fi", type=int, default=0)
    ap.add_argument("--to", dest="ti", type=int, default=None)
    a = ap.parse_args()
    sys.exit(Driver(a.dump, a.out).run(a.fi, a.ti))
