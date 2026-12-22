#!/usr/bin/env python3
"""Real-key boss driver for UNDERTALE: OVERWRITE (pass 14).

Plays the FRISK boss (phases 1, 2, 3) to victory in the real window with real
OS key events, then plays the ending choice: `--ending erase|reset`.

Feedback comes from the game's own trace files (launch with `--trace-rooms`):
- user://boss_trace.log `B phase= state= boss= hp= attack= ow= load= lt= p3t=
  rw= det= sx= sy= fx= fy= n= nx= ny= nd= nk= menu= sub= nsub= st=`
- user://walk_trace.log `S room=... estage=... esel=...`
"""
import argparse, os, subprocess, sys, time

KEY = {"left": "123", "right": "124", "down": "125", "up": "126",
       "z": "6", "x": "7", "enter": "36", "esc": "53"}
UD = os.path.expanduser("~/Library/Application Support/Godot/app_userdata/UNDERTALE- OVERWRITE")
INT_KEYS = {"phase", "state", "boss", "hp", "attack", "ow", "load", "sx", "sy", "fx", "fy", "n", "nx", "ny", "nd", "menu", "sub", "nsub", "esel"}
FLOAT_KEYS = {"lt", "p3t", "rw", "det", "st"}
STATE_NAMES = {0: "INTRO", 1: "MENU", 2: "ACT_SUB", 3: "ITEM_SUB", 4: "MERCY_SUB", 5: "FIGHT_AIM", 6: "ATTACK_ANIM",
               7: "RESULT", 8: "ENEMY_TALK", 9: "ENEMY_ATTACK", 10: "LOAD_GRAB", 11: "FRISK_ITEM", 12: "PHASE_TRANSITION",
               13: "PHASE3", 14: "VICTORY", 15: "LOSE"}


def parse_line(ln):
    d = {}
    for kv in ln.split()[1:]:
        if "=" not in kv:
            continue
        k, v = kv.split("=", 1)
        if k in INT_KEYS:
            try: d[k] = int(v)
            except ValueError: d[k] = 0
        elif k in FLOAT_KEYS:
            try: d[k] = float(v)
            except ValueError: d[k] = 0.0
        else:
            d[k] = v
    return d


def tail_lines(path, nbytes=6000):
    try:
        with open(path, "rb") as f:
            f.seek(0, 2); sz = f.tell(); f.seek(max(0, sz - nbytes))
            return f.read().decode("utf-8", "ignore").splitlines()
    except Exception:
        return []


class Boss:
    def __init__(self, out, ending):
        self.out = out; os.makedirs(out, exist_ok=True)
        self.ending = ending
        self.pid = self.wid = None
        self.logf = open(os.path.join(out, "bossplay.log"), "a")
        self.t0 = time.time()
        self.bt = os.path.join(UD, "boss_trace.log")
        self.st = os.path.join(UD, "walk_trace.log")
        self.last_shot = {}
        self.phase_t = {}
        self.phase_seen = set()
        self.last_log = 0.0
        self.lose_count = 0
        self.item_cd = 0.0
        self.in_lose = False
        self.no_items = False

    def log(self, msg):
        line = "[%7.2f] %s" % (time.time() - self.t0, msg)
        print(line, flush=True); self.logf.write(line + "\n"); self.logf.flush()

    def find_window(self):
        for _ in range(40):
            r = subprocess.run(["/tmp/tools/win", "list"], capture_output=True, text=True).stdout
            for ln in r.splitlines():
                if "UNDERTALE: OVERWRITE" in ln and "(DEBUG)" not in ln:
                    p = ln.split(); self.pid, self.wid = p[0], p[1]; return True
            time.sleep(0.25)
        return False

    def raise_win(self):
        subprocess.run(["/tmp/tools/win", "raise", self.pid], capture_output=True)

    def hold(self, key, ms):
        self.raise_win()
        subprocess.run(["/tmp/tools/keytool", "key", KEY[key], str(int(ms))], capture_output=True)

    def tap(self, key, ms=50):
        self.raise_win()
        subprocess.run(["/tmp/tools/keytool", "key", KEY[key], str(ms)], capture_output=True)

    def shot(self, name):
        t = time.time()
        if name in self.last_shot and t - self.last_shot[name] < 0.8:
            return
        self.last_shot[name] = t
        subprocess.run(["screencapture", "-x", "-o", "-l", self.wid, os.path.join(self.out, name + ".png")], capture_output=True)

    def bstate(self):
        st = {}
        for ln in reversed(tail_lines(self.bt)):
            if ln.startswith("B "):
                st = parse_line(ln); break
        return st

    def sstate(self):
        st = {}
        for ln in reversed(tail_lines(self.st, 3000)):
            if ln.startswith("S "):
                st = parse_line(ln); break
        return st

    # ------------------------------------------------------------------ menu
    def tap_wait(self, key, field, ms=45, timeout=0.7):
        """Tap a key and wait until the boss trace shows `field` changed."""
        b = self.bstate(); old = b.get(field)
        self.tap(key, ms)
        t0 = time.time()
        while time.time() - t0 < timeout:
            time.sleep(0.05)
            b = self.bstate()
            if b.get(field) != old:
                break
        return b

    def wait_state_change(self, s0, timeout=3.6):
        """Wait for the boss to leave state s0 without pressing anything (RESULT/talk auto-advance)."""
        t0 = time.time(); b = self.bstate()
        while time.time() - t0 < timeout:
            time.sleep(0.06)
            b = self.bstate()
            if b.get("state", -1) != s0:
                return b
        return b

    def z_advance(self, s0, timeout=1.8):
        """Press Z once the state has been stable for a moment, then wait for the next state."""
        t0 = time.time()
        while time.time() - t0 < timeout:
            b = self.bstate()
            if b.get("state", -1) != s0:
                return b
            if b.get("st", 1.0) >= 0.35:
                self.tap("z", 45)
                return self.wait_state_change(s0, max(0.6, timeout - (time.time() - t0)))
            time.sleep(0.08)
        return self.bstate()

    def menu_pick(self, target, field):
        """Move the highlighted menu/sub-menu entry to `target` using real keys."""
        key = "right" if field == "menu" else "down"
        for _ in range(8):
            b = self.bstate()
            cur = b.get(field, 0)
            if cur == target:
                return True
            b = self.tap_wait(key if target > cur else ("left" if field == "menu" else "up"), field)
            if b.get(field) == cur and b.get("state", 1) not in (1, 2, 3, 4):
                return False
        return False

    @staticmethod
    def parse_bul(s):
        out = []
        for part in s.split(";"):
            f = part.split(":")
            if len(f) < 9:
                continue
            try:
                out.append((f[0], float(f[1]), float(f[2]), float(f[3]), float(f[4]), float(f[5]), float(f[6]), float(f[7]), f[8] == "1"))
            except ValueError:
                pass
        return out

    def plan_move(self, sx, sy, bul, dt_total=0.52, dt=0.065, bounds=(44.0, 596.0, 262.0, 378.0), speed=95.0, tx=320.0, ty=330.0, pull=0.004):
        """Pick the 8-way move with the fewest predicted hits / closest misses."""
        bx0, bx1, by0, by1 = bounds
        cands = [(0, 0), (-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, -1), (-1, 1), (1, 1)]
        nsteps = int(dt_total / dt)
        best = (1e9, 0, 0)
        for dx, dy in cands:
            px, py = sx, sy
            cost = 0.0
            for k in range(1, nsteps + 1):
                t = k * dt
                px = min(bx1, max(bx0, px + dx * speed * dt))
                py = min(by1, max(by0, py + dy * speed * dt))
                for kind, bx, by, vx, vy, hw, hh, life, iswarn in bul:
                    nx2 = bx + vx * t
                    ny2 = by + vy * t
                    if iswarn:
                        # warning turns into a slash at t = life, for 0.22 s
                        if life - 0.02 <= t <= life + 0.24:
                            if abs(px - nx2) < hw + 6:
                                cost += 120.0
                    else:
                        if t > life:
                            continue
                        ox = max(0.0, abs(px - nx2) - hw)
                        oy = max(0.0, abs(py - ny2) - hh)
                        od = (ox * ox + oy * oy) ** 0.5
                        if od < 5.0:
                            cost += 90.0
                        elif od < 24.0:
                            cost += (24.0 - od) * 1.2
                if dx == 0 and dy == 0:
                    cost += 0.01
            # Drift toward the target point (lower middle in battles, the SAVE button in phase 3).
            cost += pull * (abs(px - tx) + 0.6 * abs(py - ty))
            if cost < best[0]:
                best = (cost, dx, dy)
        return best[1], best[2]

    def dodge(self):
        b = self.bstate()
        if b.get("state") != 9:
            return
        sx, sy = b.get("sx", 320), b.get("sy", 330)
        bul = self.parse_bul(str(b.get("bul", "")))
        dx, dy = self.plan_move(sx, sy, bul)
        keys = []
        if dx < 0: keys.append("left")
        if dx > 0: keys.append("right")
        if dy < 0: keys.append("up")
        if dy > 0: keys.append("down")
        if not keys:
            time.sleep(0.04)
            return
        if len(keys) == 2:
            # diagonal via short alternating holds
            self.hold(keys[0], 45); self.hold(keys[1], 45)
        else:
            self.hold(keys[0], 120)
        time.sleep(0.015)

    # ---------------------------------------------------------------- phase 3
    def p3_step(self):
        b = self.bstate()
        if b.get("state") != 13:
            return
        sx, sy = b.get("sx", 320), b.get("sy", 404)
        det = b.get("det", 0.0)
        if det >= 100.0:
            self.tap("x", 50); time.sleep(0.06)
        bul = self.parse_bul(str(b.get("bul", "")))
        dx, dy = self.plan_move(sx, sy, bul, dt_total=0.46, dt=0.06,
                                bounds=(20.0, 620.0, 20.0, 434.0), speed=105.0, tx=320.0, ty=143.0, pull=0.02)
        keys = []
        if dx < 0: keys.append("left")
        if dx > 0: keys.append("right")
        if dy < 0: keys.append("up")
        if dy > 0: keys.append("down")
        if not keys:
            self.tap("z", 45)
            time.sleep(0.03)
            return
        if len(keys) == 2:
            self.hold(keys[0], 45); self.hold(keys[1], 45)
        else:
            self.hold(keys[0], 85)
        if abs(sx - 320) <= 46 and 122 <= sy <= 164:
            self.tap("z", 40)
        time.sleep(0.015)

    # ------------------------------------------------------------------- main
    def play_boss(self, max_time=900.0):
        start = time.time()
        while time.time() - start < max_time:
            s = self.sstate()
            room = str(s.get("room", ""))
            if "ending" in room.lower() or "estage" in s:
                return "ending"
            b = self.bstate()
            if not b:
                time.sleep(0.08); continue
            st = b.get("state", -1)
            phase = b.get("phase", 1)
            if b.get("hp", 0) > 0 and st != 15:
                self.in_lose = False
            if st == 0:
                self.no_items = False
            if phase not in self.phase_seen:
                self.phase_seen.add(phase)
                self.phase_t[phase] = time.time() - self.t0
                self.log("PHASE %d reached at %.1fs (hp=%d boss=%d)" % (phase, time.time() - self.t0, b.get("hp", 0), b.get("boss", 0)))
                self.shot("boss_phase%d_start" % phase)
            now = time.time()
            if now - self.last_log >= 1.5:
                self.last_log = now
                self.log("phase=%d %s boss=%d hp=%d ow=%d atk=%d %s" % (
                    phase, STATE_NAMES.get(st, str(st)), b.get("boss", 0), b.get("hp", 0), b.get("ow", 0), b.get("attack", 0),
                    ("p3t=%.1f rw=%.0f det=%.0f" % (b.get("p3t", 0.0), b.get("rw", 0.0), b.get("det", 0.0))) if st == 13 else ""))
            if st == 1:  # MENU
                hp = b.get("hp", 0); ow = b.get("ow", 0)
                if hp <= 11 and now >= self.item_cd and not self.no_items:
                    if self.menu_pick(2, "menu"):
                        self.item_cd = now + 2.0
                        self.tap_wait("z", "state")
                    continue
                else:
                    target = 3 if ow >= 3 else 1
                    if not self.menu_pick(target, "menu"):
                        continue
                self.tap_wait("z", "state"); time.sleep(0.05)
            elif st == 2:  # ACT_SUB: OVERWRITE (index 2)
                if self.menu_pick(2, "sub"):
                    self.tap_wait("z", "state")
                time.sleep(0.05)
            elif st == 3:  # ITEM_SUB: first item or BACK
                if b.get("nsub", 0) <= 1:
                    self.no_items = True
                    self.tap_wait("x", "state")
                else:
                    if self.menu_pick(0, "sub"):
                        self.tap_wait("z", "state")
                time.sleep(0.05)
            elif st == 4:  # MERCY_SUB: Overwrite Save (index 1) when meter is full
                if b.get("ow", 0) >= 3:
                    if self.menu_pick(1, "sub"):
                        self.tap_wait("z", "state")
                else:
                    self.tap_wait("x", "state")
                time.sleep(0.05)
            elif st in (0, 12):  # intro / phase transition lines: one Z, then wait for the next state
                self.z_advance(st)
            elif st in (7, 8):  # result / enemy talk: auto-advances; never fire a blind Z near the MENU
                self.wait_state_change(st, 3.6)
            elif st == 14:  # victory lines: auto-advance, Z only once stable
                self.shot("boss_victory")
                self.z_advance(14, 3.4)
            elif st == 9:
                self.dodge()
            elif st == 10:
                self.shot("boss_load_grab")
                self.tap("z", 25); time.sleep(0.025)
            elif st == 13:
                self.shot("boss_phase3")
                self.p3_step()
            elif st == 11:
                self.tap("z", 45); time.sleep(0.2)
            elif st == 15:
                if not self.in_lose:
                    self.in_lose = True
                    self.lose_count += 1
                    self.log("LOSE state reached (hp=%d phase=%d) lose #%d; pressing Z to retry" % (b.get("hp", 0), phase, self.lose_count))
                    self.shot("boss_lose_%d" % self.lose_count)
                    if self.lose_count >= 4:
                        return "lose"
                    time.sleep(1.0)
                    self.tap("z", 50); time.sleep(1.0)
                    t1 = time.time()
                    while time.time() - t1 < 6.0 and self.bstate().get("state") == 15:
                        time.sleep(0.2)
                        if self.bstate().get("hp", 0) > 0:
                            self.in_lose = False
                else:
                    time.sleep(0.2)
            else:
                time.sleep(0.05)
        return "timeout"

    def play_ending(self):
        # Wait for the Ending scene choice.
        stage = None
        t0 = time.time()
        while time.time() - t0 < 40.0:
            s = self.sstate()
            if "ending" in str(s.get("room", "")).lower() or "estage" in s:
                stage = s.get("estage")
                self.log("ending scene reached: estage=%s" % stage)
                break
            time.sleep(0.2)
        if stage is None:
            self.log("ending scene NOT reached"); return False
        self.shot("ending_arrival")
        want = 0 if self.ending == "erase" else 1
        # Choice screen: wait until epilogue input is accepted, pick the side.
        t0 = time.time()
        while time.time() - t0 < 25.0:
            s = self.sstate()
            stage = s.get("estage")
            if stage == "choice":
                sel = s.get("esel", 0)
                if sel != want:
                    self.tap("left" if want == 0 else "right", 50); time.sleep(0.2); continue
                if want == 0:
                    self.tap("left", 45); time.sleep(0.15)
                self.shot("ending_choice_%s" % self.ending)
                self.log("choice screen: selected=%d -> confirming %s" % (want, self.ending))
                self.tap("z", 50)
                time.sleep(0.8)
                break
            else:
                self.tap("z", 45); time.sleep(0.4)
        # Epilogue dialog: press Z until summary.
        t0 = time.time(); epi = 0
        while time.time() - t0 < 120.0:
            s = self.sstate()
            stage = s.get("estage")
            if stage == "epilogue":
                epi += 1
                if epi in (3, 9):
                    self.shot("ending_epilogue_%s_%d" % (self.ending, epi))
                self.tap("z", 45); time.sleep(0.42)
            elif stage == "summary":
                break
            else:
                time.sleep(0.15)
        self.shot("ending_summary_%s" % self.ending)
        self.log("summary reached: estage=%s" % self.sstate().get("estage"))
        time.sleep(1.2)
        self.tap("z", 50)
        time.sleep(2.5)
        self.shot("ending_back_to_title")
        self.log("after summary: S=%s" % str(self.sstate()))
        return True


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("--out", default="/tmp/boss14")
    ap.add_argument("--ending", default="erase", choices=["erase", "reset"])
    ap.add_argument("--skip-boss", action="store_true")
    ap.add_argument("--max", type=float, default=900.0)
    a = ap.parse_args()
    drv = Boss(a.out, a.ending)
    if not drv.find_window():
        drv.log("window not found"); sys.exit(2)
    drv.log("window pid=%s wid=%s ending=%s" % (drv.pid, drv.wid, a.ending))
    drv.raise_win()
    res = "ending" if a.skip_boss else drv.play_boss(a.max)
    drv.log("boss result: %s lose_count=%d phase_times=%s" % (res, drv.lose_count, str(drv.phase_t)))
    ok = drv.play_ending() if res == "ending" else False
    drv.log("ending ok=%s" % ok)
    drv.log("RESULT %s ending=%s ok=%s" % (res, a.ending, ok))
    sys.exit(0 if (res == "ending" and ok) else 1)
