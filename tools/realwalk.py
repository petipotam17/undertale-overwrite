#!/usr/bin/env python3
"""Real-key walking driver for UNDERTALE: OVERWRITE (pass 14).

Drives the exported macOS build in its real window with real OS key events
(tools/keytool, tools/win, screencapture). The game is launched with
`-- --trace-rooms`: main.gd writes one state line every 0.12 s to
user://walk_trace.log: room, player x/y, plates bitmask, exits open bitmask,
dialog open (0/1) and battle/boss active (0/1).

The driver reads that state as closed-loop feedback:
- dialog open  -> press Z until it closes (never counted as "stuck");
- battle open  -> spare sequence with real keys (ACT > OVERWRITE, MERCY > SPARE);
- otherwise    -> short arrow-key bursts toward the next BFS waypoint;
- no movement for 3 s -> press Z, back off, turn, press Z, retry, spare the
  battle if still frozen, and log everything.

Per room: one screenshot. Per transition: three screenshots.
"""
import json, os, re, subprocess, sys, time

KEY = {"left": "123", "right": "124", "down": "125", "up": "126",
       "z": "6", "x": "7", "enter": "36", "esc": "53"}
SPEED = 118.0
DIRS = [("left", -1, 0), ("right", 1, 0), ("up", 0, -1), ("down", 0, 1)]


class Driver:
    def __init__(self, dump_path, out_dir):
        self.data = json.load(open(dump_path))
        # Pass P1: walk the real traversal order (WALK_ROUTE), dead ends included.
        self.order = self.data.get("walk_route") or self.data["order"]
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
        time.sleep(0.08)

    def hold(self, key, ms):
        self.raise_win()
        subprocess.run(["/tmp/tools/keytool", "key", KEY[key], str(int(ms))], capture_output=True)

    def tap(self, key, ms=70):
        self.raise_win()
        subprocess.run(["/tmp/tools/keytool", "key", KEY[key], str(ms)], capture_output=True)

    def shot(self, path):
        subprocess.run(["screencapture", "-x", "-o", "-l", self.wid, path], capture_output=True)

    # ------------------------------------------------------------ game feedback
    def state(self):
        st = {"room": None, "x": None, "y": None, "dlg": 0, "battle": 0, "plates": "", "exits": "", "busy": 0, "opt": 0, "save": 0, "tr": 0, "key": 0}
        try:
            with open(self.trace, "rb") as f:
                f.seek(0, 2)
                sz = f.tell()
                f.seek(max(0, sz - 4000))
                lines = f.read().decode("utf-8", "ignore").splitlines()
        except Exception:
            return st
        for ln in reversed(lines):
            if not ln.startswith("S "):
                continue
            for kv in ln.split()[1:]:
                if "=" not in kv:
                    continue
                k, v = kv.split("=", 1)
                if k in ("x", "y", "dlg", "battle", "busy", "opt", "save", "tr", "key", "kc", "bst", "bmenu", "bsub", "bnsub"):
                    try:
                        st[k] = int(v)
                    except Exception:
                        pass
                else:
                    st[k] = v
            if st["room"] is not None:
                break
        st.setdefault("kd", "")
        return st

    def pos(self, st=None):
        st = st or self.state()
        if st["x"] is None or st["x"] < 0:
            return None
        return float(st["x"]), float(st["y"])

    def wait_room(self, rid, timeout=6.0):
        t = time.time()
        while time.time() - t < timeout:
            if self.state()["room"] == rid:
                return True
            time.sleep(0.12)
        return False

    # ------------------------------------------------------------ busy states
    def clear_dialog(self, max_z=12):
        """Press Z while a dialog box is open. Returns True if a dialog was cleared."""
        did = False
        for _ in range(max_z):
            st = self.state()
            if not st["dlg"]:
                return did
            self.tap("z"); time.sleep(0.42)
            did = True
        return did

    def tap_wait(self, key, field, ms=45, timeout=0.8, other=None):
        """Tap a key and wait until the trace shows `field` changed (or `other` reached)."""
        st = self.state(); old = st.get(field)
        self.tap(key, ms)
        t0 = time.time()
        while time.time() - t0 < timeout:
            time.sleep(0.06)
            st = self.state()
            if st.get(field) != old or (other is not None and st.get(other[0]) == other[1]):
                break
        return st

    def spare_battle(self):
        """Spare the current survivor using battle state from the trace:
        ACT > OVERWRITE (calms it), then MERCY > Spare (first entry, never Flee)."""
        self.log("battle detected: ACT > OVERWRITE, MERCY > SPARE with real keys")
        t0 = time.time()
        did_ow = False
        while time.time() - t0 < 45.0 and self.state()["battle"]:
            st = self.state()
            bst = st.get("bst", -1)
            if bst == 1:  # MENU: ACT first (1), then MERCY (3) once the monster is calmed
                target = 3 if did_ow else 1
                cur = st.get("bmenu", 0)
                if cur != target:
                    self.tap_wait("right" if cur < target else "left", "bmenu")
                else:
                    self.tap_wait("z", "bst")
            elif bst == 2:  # ACT_SUB: OVERWRITE is index 2
                cur = st.get("bsub", 0)
                if cur != 2:
                    self.tap_wait("down" if cur < 2 else "up", "bsub")
                else:
                    did_ow = True
                    self.tap_wait("z", "bst")
            elif bst == 4:  # MERCY_SUB: Spare is index 0 (index 1 would be Flee)
                cur = st.get("bsub", 0)
                if cur != 0:
                    self.tap_wait("up", "bsub")
                else:
                    self.tap_wait("z", "bst")
            elif bst == 7:  # RESULT: let it time out; a blind Z here could pick FIGHT next
                time.sleep(0.12)
            elif bst in (0, 8, 11):  # intro / enemy talk / win: one Z, then wait for the state to move on
                self.tap("z", 45)
                t1 = time.time()
                while time.time() - t1 < 1.2 and self.state().get("bst") == bst:
                    time.sleep(0.08)
            elif bst == 9:  # enemy attack: try to dodge with the arrow keys
                self.hold("left" if (time.time() * 3) % 2 < 1 else "right", 150); time.sleep(0.06)
            else:
                time.sleep(0.12)
        self.log("battle finished: %s" % ("back to overworld" if not self.state()["battle"] else "STILL IN BATTLE"))

    # -------------------------------------------------------------- pathfinding
    def path(self, rid, start, goal, rx=14, ry=18):
        room = self.rooms[rid]
        # Pass P1: rooms can be larger than 640x480 (multi-screen rooms keep their capture size).
        RW, RH = (room.get("size") or [640, 480])
        G = 4; W, H = int(RW) // G, int(RH) // G

        def free(x, y):
            px, py = x * G + G / 2.0, y * G + G / 2.0
            if px < 8 or py < 8 or px > RW - 8 or py > RH - 8:
                return False
            for b in room["blockers"]:
                bx, by, bw, bh = b
                if px > bx - rx and px < bx + bw + rx and py > by - ry and py < by + bh + ry:
                    return False
            for n in room.get("npcs", []):
                w, h = float(n["size"][0]), float(n["size"][1])
                rw = min(40.0, max(18.0, w * 0.35)) / 2.0 + rx
                rh = min(68.0, max(16.0, h * 0.6)) / 2.0 + ry
                cy = n["y"] - h * 0.3
                if abs(px - n["x"]) < rw and abs(py - cy) < rh:
                    return False
            return True

        def cell(p):
            return (min(W - 1, max(0, int(p[0] // G))), min(H - 1, max(0, int(p[1] // G))))

        def nearest_free(c0, maxrad=18):
            if free(*c0):
                return c0
            best = None; bd = 1e9
            for dx in range(-maxrad, maxrad + 1):
                for dy in range(-maxrad, maxrad + 1):
                    c = (c0[0] + dx, c0[1] + dy)
                    d = dx * dx + dy * dy
                    if d < bd and 0 <= c[0] < W and 0 <= c[1] < H and free(*c):
                        best = c; bd = d
            return best

        s = nearest_free(cell(start))
        g = nearest_free(cell(goal))
        if s is None or g is None:
            return None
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
    def steer(self, target, rid, tol=6.0, timeout=16.0):
        t0 = time.time(); stall = 0.0; recov = 0; last = None
        while time.time() - t0 < timeout:
            st = self.state()
            if st["room"] != rid:
                return False
            if st["opt"] or st["save"]:
                self.log("panel open in %s (opt=%d save=%d): closing with X" % (rid, st["opt"], st["save"]))
                self.tap("x"); time.sleep(0.45)
                stall = 0.0; last = None
                continue
            if st["dlg"]:
                self.clear_dialog()
                stall = 0.0; last = None
                continue
            if st["battle"]:
                self.spare_battle()
                stall = 0.0; last = None
                continue
            if st["busy"] or st["tr"]:
                time.sleep(0.15); continue
            p = self.pos(st)
            if p is None:
                time.sleep(0.12); continue
            dx, dy = target[0] - p[0], target[1] - p[1]
            if abs(dx) <= tol and abs(dy) <= tol:
                return True
            if abs(dx) >= abs(dy):
                key, d = ("right" if dx > 0 else "left"), dx
            else:
                key, d = ("down" if dy > 0 else "up"), dy
            burst = max(100, min(460, abs(d) / SPEED * 1000.0 * 0.85))
            self.hold(key, burst)
            time.sleep(0.10)
            st2 = self.state()
            p2 = self.pos(st2)
            if st2["dlg"] or st2["battle"]:
                continue
            moved = 999.0 if p2 is None else abs(p2[0] - p[0]) + abs(p2[1] - p[1])
            if moved < 1.2:
                stall += burst / 1000.0
            else:
                stall = max(0.0, stall - 0.25)
            if stall >= 3.0:
                recov += 1
                self.log("watchdog: no movement for 3s at %s in %s (target %s, state %s); slide / Z / back off / turn, retry #%d" % (str(p), rid, str(target), str(st), recov))
                # Slide along the other axis first (corner clipping of the 18x12 feet box).
                if key in ("left", "right") and abs(dy) > tol:
                    self.hold("down" if dy > 0 else "up", min(320, max(120, abs(dy) / SPEED * 1000.0 * 0.9)))
                elif key in ("up", "down") and abs(dx) > tol:
                    self.hold("right" if dx > 0 else "left", min(320, max(120, abs(dx) / SPEED * 1000.0 * 0.9)))
                time.sleep(0.12)
                # Then probe around the obstacle: perpendicular up, then down, then back.
                if key in ("left", "right"):
                    probes = [("up", 260), ("down", 520), ("up", 260)]
                else:
                    probes = [("left", 260), ("right", 520), ("left", 260)]
                for pk, pms in probes:
                    p0 = self.pos()
                    self.hold(pk, pms); time.sleep(0.12)
                    p1 = self.pos()
                    if p0 is not None and p1 is not None and abs(p1[0] - p0[0]) + abs(p1[1] - p0[1]) > 6:
                        break
                stall = 0.0
                continue
                self.clear_dialog(4)
                self.hold("left" if key in ("right", "left") else "up", 250)
                time.sleep(0.12)
                self.tap("z"); time.sleep(0.45)
                self.clear_dialog(4)
                back = {"left": "right", "right": "left", "up": "down", "down": "up"}[key]
                self.hold(back, 250); time.sleep(0.12)
                if recov >= 2 and self.state()["battle"]:
                    self.spare_battle()
                    recov = 0
                stall = 0.0
        return False

    def goto(self, target, rid, tol=6.0, timeout=20.0):
        st = self.state()
        while st["dlg"] or st["battle"]:
            if st["dlg"]:
                self.clear_dialog()
            if st["battle"]:
                self.spare_battle()
            st = self.state()
            if st["room"] != rid:
                return False
        p = self.pos(st)
        if p is None:
            time.sleep(0.3); p = self.pos()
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

    # ------------------------------------------------------------------- rooms
    def wait_menu(self, timeout=4.0):
        """Dismiss dialogs until the overworld menu is active and stable."""
        t0 = time.time()
        while time.time() - t0 < timeout:
            st = self.state()
            if st["room"] not in (None, "ruins_entry", "?") and not st["dlg"] and not st["battle"]:
                pass
            if st["dlg"]:
                self.clear_dialog(); continue
            if st["battle"]:
                self.spare_battle(); continue
            time.sleep(0.15)
            if not self.state()["dlg"]:
                return True
        return True

    def special(self, rid):
        visited = []
        if rid == "snowdin":
            self.clear_dialog()
            for p in [(104, 320), (560, 360)]:
                visited.append(p)
                if not self.goto(p, rid, tol=8.0): break
                time.sleep(0.3); self.tap("z"); time.sleep(0.6); self.clear_dialog(6)
        elif rid == "waterfall":
            # Chimes puzzle: pale, then cyan, then rose.
            seq = [("pale", (320, 226)), ("cyan", (84, 282)), ("rose", (566, 270))]
            for name, p in seq:
                if not self.goto(p, rid, tol=4.0):
                    self.log("chimes: cannot reach %s at %s" % (name, str(p)))
                visited.append(p)
                time.sleep(0.3)
                self.tap("z"); time.sleep(0.5)
                self.clear_dialog(6)
                st = self.state()
                self.log("chimes ring %s at %s: exits=%s dlg=%d" % (name, str(self.pos(st)), st["exits"], st["dlg"]))
        elif rid == "hotland":
            # Spare the Vegetoid so the CORE keypad unlocks, then type 3-1-5.
            self.clear_dialog()
            self.goto((352, 340), rid); time.sleep(0.3)
            self.tap("z"); time.sleep(0.8)
            self.clear_dialog(6)
            if self.state()["battle"]:
                self.spare_battle()
            self.clear_dialog(8)
            time.sleep(0.4)
            self.log("hotland: vegetoid done, battle=%d -> keypad" % self.state()["battle"])
            self.goto((333, 420), rid, tol=3.0); time.sleep(0.3)
            self.tap("z"); time.sleep(0.6)
            self.clear_dialog(6)
            t0 = time.time()
            while time.time() - t0 < 4.0 and not self.state()["key"]:
                time.sleep(0.15)
            st = self.state()
            self.log("keypad open: key=%s kc=%s kd=%s" % (str(st["key"]), str(st.get("kc")), str(st.get("kd"))))
            if st["key"]:
                code = [3, 1, 5]
                for i2, dgt in enumerate(code):
                    for _ in range(dgt):
                        self.tap("up", 45); time.sleep(0.13)
                    st2 = self.state()
                    if i2 < 2:
                        self.tap("right", 45); time.sleep(0.15)
                    self.log("keypad digit %d -> kc=%s kd=%s" % (i2, str(st2.get("kc")), str(st2.get("kd"))))
                self.tap("z", 45); time.sleep(0.6)
                self.clear_dialog(6)
                st3 = self.state()
                self.log("keypad confirm: exits=%s key=%s dlg=%d" % (st3["exits"], str(st3["key"]), st3["dlg"]))
        elif rid == "ruins_toriel_home":
            self.goto((505, 282), rid); time.sleep(0.3)
            self.tap("z"); time.sleep(0.7); self.clear_dialog(16)

    def chapter_plates(self):
        rid = "ruins_entry"
        for i, p in enumerate([(140, 390), (500, 390), (320, 430)]):
            ok = self.goto(p, rid, tol=4.0)
            st = self.state()
            self.log("plate %d %s reached=%s pos=%s plates=%s dlg=%d" % (i + 1, str(p), ok, str(self.pos(st)), st["plates"], st["dlg"]))
            # Solve dialog (2 lines) may open as soon as the 3rd plate wakes.
            self.clear_dialog(6)
            if i == 2:
                t0 = time.time()
                while time.time() - t0 < 5.0 and (self.state()["dlg"] or "0" in self.state()["plates"] or "0" in self.state()["exits"]):
                    if self.state()["dlg"]:
                        self.clear_dialog(4)
                    else:
                        time.sleep(0.2)
                st = self.state()
                self.log("runes after plate 3: plates=%s exits=%s dlg=%d" % (st["plates"], st["exits"], st["dlg"]))

    def _corridor_box(self, rid, ex, nxt):
        """Last Corridor - Dimensional Box: a maze of 20 px corridors. The one
        passage found by the 8 px walker goes (74,332) -> (120,336) -> down to
        y 384 -> right to x 424 -> up to y 352 -> right to x 616 -> exit.
        Real keys: steer waypoint by waypoint with a 2 px tolerance, then push
        right through the exit zone. (A straight run at y 334 hit the column at
        x 128..208 and stopped at x 382.)"""
        way = [(120.0, 336.0), (120.0, 384.0), (424.0, 384.0), (424.0, 352.0), (614.0, 352.0)]
        for wp in way:
            ok = False
            for _ in range(3):
                if self.state()["room"] != rid:
                    return True
                if self.steer(wp, rid, tol=2.0, timeout=14.0):
                    ok = True
                    break
            if not ok:
                self.log("corridor_box: stuck before %s at %s" % (str(wp), str(self.pos())))
        t0 = time.time()
        while time.time() - t0 < 2.0:
            if self.state()["room"] != rid:
                return True
            p = self.pos()
            if p is None or p[0] < 606.0:
                self.steer((614.0, 352.0), rid, tol=2.0, timeout=6.0)
                continue
            self.hold("right", 120)
            time.sleep(0.04)
            if self.state()["room"] == nxt:
                return True
        return self.wait_room(nxt, 4.0)

    def go_exit(self, rid, nxt):
        room = self.rooms[rid]
        idx = None
        for i, e in enumerate(room["exits"]):
            if e["to"] == nxt:
                idx = i; ex = e
        if idx is None:
            self.log("NO EXIT %s -> %s" % (rid, nxt)); return False
        goal = (ex["x"] + ex["w"] / 2.0, ex["y"] + ex["h"] / 2.0)
        solved_once = False
        for attempt in range(5):
            st = self.state()
            ex_open = st["exits"][idx] == "1" if idx < len(st["exits"]) else True
            if not ex_open:
                self.log("exit %s -> %s is sealed (exits=%s plates=%s); solving/advancing first" % (rid, nxt, st["exits"], st["plates"]))
                self.clear_dialog(6); time.sleep(0.5)
                if rid == "ruins_entry":
                    self.chapter_plates()
                elif not solved_once:
                    solved_once = True
                    self.special(rid)
                else:
                    time.sleep(0.4)
                continue
            self.clear_dialog(4)
            start = self.pos(st) if attempt else tuple(room["spawn"])
            if start is None:
                start = tuple(room["spawn"])
            pts = self.path(rid, start, goal)
            if pts is None:
                self.log("NO PATH %s -> %s" % (rid, nxt)); return False
            ok = True
            for pt in pts:
                if not self.steer(pt, rid, tol=5.0):
                    ok = False; break
            if not ok:
                self.steer(goal, rid, tol=4.0, timeout=6.0)
            self.steer(goal, rid, tol=2.5, timeout=5.0)
            RW2, RH2 = (room.get("size") or [640, 480])
            push = "right" if ex["x"] + ex["w"] >= RW2 - 40 else ("left" if ex["x"] <= 40 else ("down" if ex["y"] + ex["h"] >= RH2 - 30 else "up"))
            t = os.path.join(self.out, "trans", "%02d_%s_to_%s" % (self.idx, rid, nxt))
            self.raise_win()
            # Pass P1: push in short bursts and stop as soon as the room changes;
            # a single 700 ms hold kept walking in the NEW room and, when the room
            # was entered from its right exit (the arrival is 74 px from that edge),
            # sent the player straight back through the exit behind him.
            t0p = time.time()
            while time.time() - t0p < 1.8:
                self.hold(push, 110)
                time.sleep(0.04)
                if self.state()["room"] == nxt:
                    break
            if self.state()["room"] != nxt:
                self.hold(push, 160); time.sleep(0.08)
            for k in range(3):
                self.shot(t + "_%d.png" % k); time.sleep(0.11)
            ok = self.wait_room(nxt, 5.0)
            time.sleep(1.4)
            rs = os.path.join(self.out, "%02d_%s.png" % (self.idx + 1, nxt))
            self.shot(rs)
            if ok:
                return True
            self.log("watchdog: %s -> %s not entered (state %s); back off, turn, Z, retry #%d" % (rid, nxt, str(self.state()), attempt + 1))
            self.tap("z"); time.sleep(0.45)
            self.clear_dialog(4)
            self.hold("left" if push == "right" else "down", 320); time.sleep(0.15)
            self.hold(push, 700); time.sleep(0.4)
        self.log("FAILED transition %s -> %s state=%s" % (rid, nxt, str(self.state())))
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
        # Opening narration: press Z until the state says the dialog is closed.
        t0 = time.time()
        while time.time() - t0 < 30.0:
            st = self.state()
            if st["room"] == "ruins_entrance" and st["dlg"] == 0:
                break
            self.tap("z"); time.sleep(0.55)
        time.sleep(0.5)
        self.shot(os.path.join(self.out, "00_ruins_entrance.png"))
        self.idx = 0
        for idx in range(from_idx, to_idx):
            rid = self.order[idx]; nxt = self.order[idx + 1]
            self.idx = idx
            t0 = time.time()
            if rid == "ruins_entry":
                self.chapter_plates()
            else:
                self.special(rid)
            self.clear_dialog(4)
            if self.state()["room"] != rid:
                if self.state()["room"] == nxt:
                    self.log("room %02d %s -> %s already entered" % (idx, rid, nxt))
                    continue
                self.log("room %02d %s expected in %s but state=%s" % (idx, rid, rid, str(self.state())))
            ok = self.go_exit(rid, nxt)
            self.log("room %02d %s -> %s %s (%.1fs) state=%s" % (idx, rid, nxt, "ok" if ok else "FAILED", time.time() - t0, str(self.state())))
            if not ok:
                break
        self.log("DONE at %d rooms, %.1fs" % (to_idx, time.time() - self.t0))
        return 0


def run_headless(game, out_dir, no_encounters=False, extra=None):
    """Pass P3: same full-route walk without any window.

    Launches the exported build (or Godot) with `--headless -- --walktest`:
    main.gd walks the whole WALK_ROUTE with the real movement actions and prints
    one line per transition. `--no-encounters` is passed through. No window,
    no keytool, no screen capture.
    """
    os.makedirs(out_dir, exist_ok=True)
    args = [game, "--headless"]
    if not game.startswith("/Applications") and os.path.exists(os.path.join(os.path.dirname(game), "project.godot")):
        pass
    cmd = [game, "--headless", "--path", ".", "--", "--walktest", "--trace-rooms"]
    if no_encounters:
        cmd.append("--no-encounters")
    if extra:
        cmd += extra
    t0 = time.time()
    r = subprocess.run(cmd, capture_output=True, text=True, cwd=os.path.dirname(os.path.abspath(__file__)) + "/..")
    out = (r.stdout or "") + (r.stderr or "")
    with open(os.path.join(out_dir, "walk_headless.log"), "w") as f:
        f.write(out)
    trans = re.findall(r"\[walk\] (\d+) (\S+) -> (\S+) \(([0-9.]+)s\)", out)
    rooms = []
    for _n, a, b, _t in trans:
        if not rooms:
            rooms.append(a)
        if b not in rooms:
            rooms.append(b)
    m = re.search(r"\[walk\] (PASS|FAIL): (\d+) rooms walked in ([0-9.]+)s, arrived in (\S+)", out)
    trace = os.path.expanduser("~/Library/Application Support/Godot/app_userdata/UNDERTALE- OVERWRITE/walk_trace.log")
    trace_rooms = []
    try:
        for ln in open(trace).read().splitlines():
            ln = ln.strip()
            if ln and (not trace_rooms or trace_rooms[-1] != ln):
                trace_rooms.append(ln)
    except Exception:
        pass
    unique_trace = []
    for rid in trace_rooms:
        if rid not in unique_trace:
            unique_trace.append(rid)
    rep = {
        "mode": "headless",
        "no_encounters": bool(no_encounters),
        "exit_code": r.returncode,
        "pass": bool(m and m.group(1) == "PASS"),
        "transitions": len(trans),
        "rooms_walked": len(rooms),
        "arrived": m.group(4) if m else None,
        "seconds": round(time.time() - t0, 1),
        "rooms_entered_trace": len(unique_trace),
        "missing": [x for x in (re.findall(r'\t"(\w+)",', open("data/world_rooms.gd").read().split("const WALK_ROUTE")[1].split("]")[0])) if x not in unique_trace],
    }
    with open(os.path.join(out_dir, "walk_headless.json"), "w") as f:
        json.dump(rep, f, indent=1)
    print(json.dumps(rep))
    for n, a, b, t in trans[-3:]:
        print("  last: %s %s -> %s (%ss)" % (n, a, b, t))
    return 0 if rep["pass"] else 1


if __name__ == "__main__":
    import argparse
    ap = argparse.ArgumentParser()
    ap.add_argument("--dump", default="/tmp/p1/rooms_dump.json")
    ap.add_argument("--out", default="/tmp/p1/walk")
    ap.add_argument("--from", dest="fi", type=int, default=0)
    ap.add_argument("--to", dest="ti", type=int, default=None)
    ap.add_argument("--no-encounters", action="store_true", help="pass --no-encounters to the game")
    ap.add_argument("--headless", action="store_true", help="walk the full route without any window (exported build headless)")
    ap.add_argument("--game", default=None, help="game binary for --headless (default: exported macOS app, else $GODOT)")
    a = ap.parse_args()
    if a.headless:
        import re as _re  # noqa: F401
        game = a.game or os.environ.get("GODOT") or "./build/macos/UNDERTALE OVERWRITE.app/Contents/MacOS/UNDERTALE- OVERWRITE"
        sys.exit(run_headless(game, a.out, a.no_encounters))
    sys.exit(Driver(a.dump, a.out).run(a.fi, a.ti))
