#!/usr/bin/env python3
"""End-to-end test: install Schemium with install.sh from the official
Guix installation image, boot it and check the desktop.

Run through tests/vm/install-test.sh, which provides QEMU, OVMF and xorriso.
Needs KVM and network access (Guix downloads substitutes). Adapted from
parti's tests/vm/guix-install.py.

  1. boot the Guix installation ISO (UEFI) with an empty 40 GB disk;
  2. get a root shell on the serial port by typing on the installer's tty3;
  3. mount a second CD carrying this checkout and parti's, and run
     install.sh with every answer given as an option;
  4. boot the installed disk, unlock LUKS at the GRUB and initrd prompts,
     log in on the serial console as the user and check the system, the
     home, River and Gliver (greetd logs the user in by itself, because
     the test passes --autologin), and save screenshots.

Transcripts and screenshots go to the work directory.
"""

import argparse
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import threading
import time

TOP = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PASSPHRASE = "correct horse battery staple"
USER = "tester"
PASSWORD = "tester-password"

class Serial:
    """The guest's ttyS0: a reader thread logs everything and keeps a buffer
    that expect() searches."""

    def __init__(self, path, log):
        for _ in range(100):
            try:
                self.sock = socket.socket(socket.AF_UNIX)
                self.sock.connect(path)
                break
            except OSError:
                time.sleep(0.1)
        else:
            raise RuntimeError(f"cannot connect to {path}")
        self.log = open(log, "ab", buffering=0)
        self.buf = b""
        self.pos = 0
        self.lock = threading.Condition()
        self.closed = False
        threading.Thread(target=self._read, daemon=True).start()

    def _read(self):
        while True:
            try:
                data = self.sock.recv(4096)
            except OSError:
                data = b""
            with self.lock:
                if not data:
                    self.closed = True
                    self.lock.notify_all()
                    return
                self.log.write(data)
                self.buf += data
                self.lock.notify_all()

    def send(self, text):
        self.sock.sendall(text.encode())

    def expect(self, pattern, timeout):
        """Wait for PATTERN (bytes regex) after the last match; return the match."""
        rx = re.compile(pattern.encode() if isinstance(pattern, str) else pattern)
        deadline = time.time() + timeout
        with self.lock:
            while True:
                m = rx.search(self.buf, self.pos)
                if m:
                    self.pos = m.end()
                    return m
                left = deadline - time.time()
                if left <= 0 or self.closed:
                    tail = self.buf[-2000:].decode(errors="replace")
                    raise TimeoutError(f"waiting for {pattern!r}; last output:\n{tail}")
                self.lock.wait(min(left, 1))

    def skip_to_end(self):
        with self.lock:
            self.pos = len(self.buf)


class QMP:
    KEYS = {" ": "spc", "\n": "ret", "-": "minus", "=": "equal", "/": "slash",
            ".": "dot", ",": "comma", ";": "semicolon", "'": "apostrophe",
            "`": "grave_accent", "[": "bracket_left", "]": "bracket_right",
            "\\": "backslash"}
    SHIFTED = {"!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6",
               "&": "7", "*": "8", "(": "9", ")": "0", "_": "minus",
               "+": "equal", ":": "semicolon", '"': "apostrophe",
               "~": "grave_accent", "{": "bracket_left", "}": "bracket_right",
               "|": "backslash", "<": "comma", ">": "dot", "?": "slash"}

    def __init__(self, path):
        for _ in range(100):
            try:
                self.sock = socket.socket(socket.AF_UNIX)
                self.sock.connect(path)
                break
            except OSError:
                time.sleep(0.1)
        self.f = self.sock.makefile("rw")
        self.f.readline()
        self.cmd("qmp_capabilities")

    def cmd(self, execute, **arguments):
        self.f.write(json.dumps({"execute": execute, "arguments": arguments}) + "\n")
        self.f.flush()
        while True:
            reply = json.loads(self.f.readline())
            if "return" in reply or "error" in reply:
                return reply

    def keys(self, *qcodes):
        self.cmd("send-key", keys=[{"type": "qcode", "data": k} for k in qcodes])
        time.sleep(0.03)

    def type(self, text):
        for c in text:
            if c.isalpha() and c.isupper():
                self.keys("shift", c.lower())
            elif c.isalnum():
                self.keys(c)
            elif c in self.KEYS:
                self.keys(self.KEYS[c])
            elif c in self.SHIFTED:
                self.keys("shift", self.SHIFTED[c])
            else:
                raise ValueError(f"cannot type {c!r}")


class VM:
    def __init__(self, workdir, name, firmware, disk, cdroms=(), memory=4096, cd_first=False):
        self.dir = workdir
        self.serial_path = os.path.join(workdir, f"{name}.serial")
        self.qmp_path = os.path.join(workdir, f"{name}.qmp")
        for p in (self.serial_path, self.qmp_path):
            if os.path.exists(p):
                os.unlink(p)
        cmd = ["qemu-system-x86_64", "-enable-kvm", "-cpu", "host",
               "-smp", "8", "-m", str(memory), "-display", "none",
               "-vga", "std",
               "-chardev", f"socket,id=ser0,path={self.serial_path},server=on,wait=off",
               "-serial", "chardev:ser0",
               "-qmp", f"unix:{self.qmp_path},server=on,wait=off",
               "-nic", "user,model=virtio-net-pci",
               "-drive", f"file={disk},if=none,id=hd0,format=qcow2,discard=unmap",
               "-device", f"virtio-blk-pci,drive=hd0,bootindex={3 if cd_first else 1}"]
        if firmware:
            code, vars_ = firmware
            cmd += ["-drive", f"if=pflash,format=raw,unit=0,readonly=on,file={code}",
                    "-drive", f"if=pflash,format=raw,unit=1,file={vars_}"]
        for i, iso in enumerate(cdroms):
            cmd += ["-drive", f"file={iso},if=none,id=cd{i},media=cdrom,readonly=on",
                    "-device", f"ide-cd,drive=cd{i}" + (",bootindex=2" if i == 0 else "")]
        self.proc = subprocess.Popen(cmd, stdin=subprocess.DEVNULL,
                                     stdout=open(os.path.join(workdir, f"{name}.qemu.log"), "w"),
                                     stderr=subprocess.STDOUT)
        self.serial = Serial(self.serial_path, os.path.join(workdir, f"{name}.log"))
        self.qmp = QMP(self.qmp_path)

    def wait(self, timeout):
        try:
            return self.proc.wait(timeout)
        except subprocess.TimeoutExpired:
            self.kill()
            raise

    def kill(self):
        if self.proc.poll() is None:
            self.proc.kill()
            self.proc.wait()


class Shell:
    """A root shell on the serial line.  Every command ends with a marker
    carrying its exit status."""

    def __init__(self, serial):
        self.serial = serial
        self.n = 0

    def setup(self):
        self.serial.send("stty -echo -onlcr cols 200; export PS1= PS2= TERM=dumb\r")
        time.sleep(1)
        self.run("true")

    def run(self, command, timeout=120, check=True):
        self.n += 1
        tag = f"SCHEMIUM{self.n:04d}"
        self.serial.skip_to_end()
        start = len(self.serial.buf)
        self.serial.send(f"{command}; echo {tag}=$?=\r")
        m = self.serial.expect(rf"{tag}=(\d+)=", timeout)
        out = self.serial.buf[start:m.start()].decode(errors="replace")
        status = int(m.group(1))
        if check and status != 0:
            raise AssertionError(f"{command!r} failed with status {status}:\n{out[-3000:]}")
        return status, out


# ---------------------------------------------------------------------------
# Test steps


def log(msg):
    print(f"[{time.strftime('%H:%M:%S')}] {msg}", flush=True)


def serial_shell_on_installer(vm, timeout=600):
    """Switch the installer's console to tty3 (root after Enter) and start an
    interactive shell on ttyS0 from there."""
    command = ("setsid -c bash --norc --noprofile -i <>/dev/ttyS0 >&0 2>&1 & "
               "sleep 1; echo SCHEMIUM-SERIAL-UP >/dev/ttyS0")
    deadline = time.time() + timeout
    time.sleep(40)
    while time.time() < deadline:
        vm.qmp.keys("ctrl", "alt", "f3")
        time.sleep(2)
        vm.qmp.keys("ret")
        time.sleep(6)
        vm.qmp.type(command + "\n")
        try:
            vm.serial.expect("SCHEMIUM-SERIAL-UP", 20)
            shell = Shell(vm.serial)
            shell.setup()
            return shell
        except TimeoutError:
            log("serial shell not up yet, retrying")
    raise TimeoutError("could not get a shell on the installer's serial port")


def copy_checkout(src, dst):
    files = subprocess.run(["git", "ls-files", "--cached", "--others", "--exclude-standard"],
                           cwd=src, check=True, capture_output=True, text=True).stdout.split()
    for f in files:
        path = os.path.join(src, f)
        if os.path.isfile(path):
            os.makedirs(os.path.dirname(os.path.join(dst, f)), exist_ok=True)
            shutil.copy2(path, os.path.join(dst, f))


def make_payload(workdir, parti):
    """An ISO with this checkout at /schemium and parti's at /parti."""
    root = os.path.join(workdir, "payload")
    shutil.rmtree(root, ignore_errors=True)
    copy_checkout(TOP, os.path.join(root, "schemium"))
    copy_checkout(parti, os.path.join(root, "parti"))
    iso = os.path.join(workdir, "payload.iso")
    subprocess.run(["xorriso", "-as", "mkisofs", "-quiet", "-R", "-V", "SCHEMIUM",
                    "-o", iso, root], check=True)
    return iso


def install(args, workdir):
    disk = os.path.join(workdir, "disk.qcow2")
    if os.path.exists(disk):
        os.unlink(disk)
    subprocess.run(["qemu-img", "create", "-q", "-f", "qcow2", disk, "40G"], check=True)
    vars_ = os.path.join(workdir, "OVMF_VARS.fd")
    shutil.copy(args.ovmf_vars, vars_)
    os.chmod(vars_, 0o644)
    firmware = (args.ovmf_code, vars_)
    # Our own image has everything on it, the official one gets a second CD.
    payload = [] if args.own_iso else [make_payload(workdir, args.parti)]

    log("booting the installation image")
    vm = VM(workdir, "install", firmware, disk, cdroms=(args.iso, *payload), memory=8192)
    try:
        sh = serial_shell_on_installer(vm)
        log("shell on the installer's serial port")
        if payload:
            sh.run("mkdir -p /payload && mount -o ro /dev/disk/by-label/SCHEMIUM /payload")
        sh.run(f"printf %s '{PASSPHRASE}' > /root/luks.key && "
               f"printf '%s\\n' '{PASSWORD}' > /root/password")
        sh.run("for i in $(seq 120); do ip -4 addr | grep -q 'inet 10\\.0\\.2\\.' && break; sleep 1; done; "
               "ip -4 addr | grep 'inet 10\\.0\\.2\\.'", timeout=150)
        sh.run("guix describe", check=False)
        installer = ("install-schemium" if args.own_iso else
                     "sh /payload/schemium/install.sh --source /payload/schemium --parti /payload/parti")
        log(f"{installer.split()[0]} (parti, then guix system init)")
        t0 = time.time()
        status, out = sh.run(
            f"{installer} "
            f"--disk /dev/vda --user {USER} --full-name 'Test User' --email test@example.org --host schemium-test "
            "--timezone Europe/Berlin --keyboard de --password-file /root/password "
            "--passphrase-file /root/luks.key --yes --serial-console --autologin "
            # tee: the serial transcript (install.log on the host) shows the
            # progress, so a hanging step can be seen while it hangs.
            "2>&1 | tee /root/install.log; s=${PIPESTATUS[0]}; tail -60 /root/install.log; (exit $s)",
            timeout=args.install_timeout, check=False)
        log(f"install.sh exited with {status} after {int(time.time() - t0)} s")
        # What was not on the image: downloads, and what had to be built.
        _, missing = sh.run("tr '\\r' '\\n' < /root/install.log | grep -aE '^(downloading|building|substituting) ' | "
                            "sed 's|/gnu/store/[a-z0-9]*-||' | sort -u", check=False)
        with open(os.path.join(workdir, "not-on-the-image.txt"), "w") as f:
            f.write(missing)
        if status != 0:
            # The build logs live in the installer's RAM; show them now.
            _, logs = sh.run("for f in $(grep -ao \"/var/log/guix/drvs/[^']*\" /root/install.log"
                             " | sort -u); do echo \"== $f\"; zcat \"$f\" | tail -120; done",
                             check=False)
            raise AssertionError(f"install.sh failed:\n{out[-5000:]}\n{logs}")
        staged = "/mnt/var/lib/schemium-checkout"
        sh.run(f"test -f {staged}/host.scm && test -f {staged}/disk.scm && "
               f"test -f /mnt/etc/schemium-passwords && cat {staged}/host.scm")
        sh.run("sync")
        vm.serial.send("/run/current-system/profile/sbin/halt\r")
        try:
            vm.wait(180)
        except subprocess.TimeoutExpired:
            log("installer did not halt; quitting QEMU after sync")
    finally:
        vm.kill()
    return disk, firmware


def screenshot(vm, workdir, name):
    path = os.path.join(workdir, f"{name}.png")
    reply = vm.qmp.cmd("screendump", filename=path, format="png")
    log(f"screenshot {path}" + (f" failed: {reply['error']}" if "error" in reply else ""))
    return path


def boot(args, workdir, disk, firmware):
    log("booting the installed system")
    vm = VM(workdir, "boot", firmware, disk, memory=4096)
    try:
        # GRUB asks; newer Guix passes the key on to the initrd, older Guix
        # asks there a second time.
        vm.serial.expect(r"Enter passphrase for", 600)
        time.sleep(0.5)
        vm.serial.send(PASSPHRASE + "\r")
        log("answered GRUB's passphrase prompt")
        m = vm.serial.expect(r"([Pp]assphrase for /dev/|luks-master-key: unlocked)", 600)
        if m.group(1).lower().startswith(b"passphrase"):
            vm.serial.send(PASSPHRASE + "\r")
            log("answered the initrd's passphrase prompt")
        else:
            log("the initrd used the key from GRUB")
        vm.serial.expect(r"login: ", 900)
        time.sleep(20)  # let greetd log the user in on the screen
        vm.serial.send(USER + "\r")
        vm.serial.expect(r"Password: ", 60)
        vm.serial.send(PASSWORD + "\r")
        vm.serial.expect(r"\$ ", 60)
        time.sleep(2)
        sh = Shell(vm.serial)
        sh.setup()
        log(f"logged in as {USER}")
        failures = []

        def check(what, command, timeout=120):
            status, out = sh.run(command, check=False, timeout=timeout)
            ok = status == 0
            log(f"  {'ok  ' if ok else 'FAIL'} {what}" + ("" if ok else f": {out[-800:]}"))
            if not ok:
                failures.append(what)

        sudo = f"printf '%s\\n' '{PASSWORD}' | sudo -S -p ''"
        check("root file system is btrfs on LUKS",
              "findmnt -no SOURCE,FSTYPE / | grep -q '^/dev/mapper/cryptroot.* btrfs'")
        check("/home is the @home subvolume", "findmnt -no OPTIONS /home | grep -q 'subvol=/@home'")
        check("first-boot password file is gone", "test ! -e /etc/schemium-passwords")
        check("the checkout is ~/schemium, owned by the user",
              "test ! -e /var/lib/schemium-checkout && test -f ~/schemium/host.scm && "
              "test \"$(stat -c %U ~/schemium/system.scm)\" = $USER && command -v schemium dev")
        check("git has the name and e-mail", "git config user.name && git config user.email")
        check("sudo works with the chosen password", f"{sudo} true")
        check("root is locked", f"{sudo} passwd -S root | grep -q ' L '")
        check("greetd runs", f"{sudo} herd status term-tty7 | grep -q 'running'")
        check("home is set up", "test -L ~/.guix-home && test -f ~/.config/gliver/init.scm")
        check("(my settings) loads",
              "guile -c \"(use-modules (my settings)) (exit (equal? (host-ref 'keyboard #f) '(\\\"de\\\")))\"")
        check("foot accepts its config", "foot --check-config")
        check("fonts from the settings", "fc-list | grep -q Libertinus && fc-list | grep -q Cascadia")
        check("River runs", "for i in $(seq 60); do pgrep -u $USER -x river && break; sleep 2; done", 150)
        check("Gliver runs", "for i in $(seq 60); do pgrep -u $USER -f gliver-real && break; sleep 2; done", 150)
        check("Gliver loaded init.scm with (my settings)",
              "for i in $(seq 30); do grep -q 'my settings) loaded' ~/.local/state/gliver/gliver.log && break; "
              "sleep 2; done; grep -q 'my settings) loaded' ~/.local/state/gliver/gliver.log", 90)
        sh.run("tail -20 ~/.local/state/gliver/gliver.log; pgrep -a -u $USER .", check=False)
        check("page loads its modules (G-Golf, GTK, WebKit)", "page --help | grep -q Usage", 120)
        check("page shows a page and writes ~/history.scm",
              "printf '<title>VM test</title>' > /tmp/page-test.html && "
              "export XDG_RUNTIME_DIR=/run/user/$(id -u) && "
              "export WAYLAND_DISPLAY=$(cd $XDG_RUNTIME_DIR && ls wayland-* | grep -v lock | head -1) && "
              "(page /tmp/page-test.html >/tmp/page-test.log 2>&1 &) && "
              "for i in $(seq 60); do grep -q 'VM test' ~/history.scm 2>/dev/null && break; sleep 2; done; "
              "grep -q '(title . \"VM test\")' ~/history.scm", 150)
        # A website, not only a file: WebKit's network process needs settings
        # schemas and certificates that a local file does not.
        check("page opens a website",
              "(page https://example.com >/tmp/page-web.log 2>&1 &) && "
              "for i in $(seq 30); do grep -q '(title . \"Example Domain\")' ~/history.scm && break; sleep 2; done; "
              "grep -q '(title . \"Example Domain\")' ~/history.scm || { tail -20 /tmp/page-web.log; false; }", 90)
        check("page's init.scm is in place", "test -f ~/.config/page/init.scm")
        check("page is the default browser",
              "xdg-mime query default x-scheme-handler/https | grep -qx page.desktop && "
              "xdg-mime query default text/html | grep -qx page.desktop")
        check("xdg-open opens an HTML file in page",
              "printf '<title>xdg-open test</title>' > /tmp/xdg-test.html && "
              "export XDG_RUNTIME_DIR=/run/user/$(id -u) && "
              "export WAYLAND_DISPLAY=$(cd $XDG_RUNTIME_DIR && ls wayland-* | grep -v lock | head -1) && "
              # In the background: without the session bus (this shell has
              # none) the page it starts runs in the foreground.
              "(xdg-open /tmp/xdg-test.html >/tmp/xdg-test.log 2>&1 &) && "
              "for i in $(seq 30); do grep -q 'xdg-open test' ~/history.scm 2>/dev/null && break; sleep 2; done; "
              "grep -q '(title . \"xdg-open test\")' ~/history.scm", 90)
        check("the programs in Hubert's list are installed",
              "for p in $(sed -n 's/^(define-program [^ ]* \"\\([^ \"]*\\).*/\\1/p' ~/.config/hubert/programs.scm); do "
              "command -v $p || exit_bad=1; done; test -z \"$exit_bad\"")
        check("passage is installed for fill-login", "command -v passage && test \"$PASSAGE_DIR\" = ~/pass")
        check("Hubert opens at login",
              "for i in $(seq 60); do pgrep -u $USER -x .hubert-real && break; sleep 2; done", 150)
        time.sleep(5)
        screenshot(vm, workdir, "desktop")
        # Hubert keeps one process for all its windows, so count Gliver's
        # windows rather than Hubert processes.
        windows = "$(grep -c 'Adding window' ~/.local/state/gliver/gliver.log)"
        sh.run(f"echo {windows} > /tmp/windows-before", check=False)
        vm.qmp.keys("meta_l", "ret")
        check("Super+Return opens a second Hubert window",
              f"for i in $(seq 30); do [ {windows} -gt $(cat /tmp/windows-before) ] && break; sleep 2; done; "
              f"[ {windows} -gt $(cat /tmp/windows-before) ] && test $(pgrep -c -u $USER -x .hubert-real) -eq 1", 90)
        vm.qmp.keys("meta_l", "shift", "ret")
        check("Super+Shift+Return opens foot",
              "for i in $(seq 30); do pgrep -u $USER -x foot && break; sleep 2; done", 90)
        time.sleep(3)
        screenshot(vm, workdir, "terminal")
        check("Gliver restarts after a crash",
              "pkill -u $USER -f gliver-real; sleep 4; pgrep -u $USER -x river && "
              "for i in $(seq 20); do pgrep -u $USER -f gliver-real && break; sleep 1; done", 60)
        vm.qmp.cmd("quit")
        vm.wait(60)
        return failures
    finally:
        vm.kill()


def main():
    p = argparse.ArgumentParser()
    p.add_argument("--iso", required=True)
    p.add_argument("--ovmf-code", required=True)
    p.add_argument("--ovmf-vars", required=True)
    p.add_argument("--parti", help="parti checkout")
    p.add_argument("--own-iso", action="store_true", help="--iso is Schemium's own image (nix run .#iso)")
    p.add_argument("--workdir", required=True)
    p.add_argument("--install-timeout", type=int, default=4 * 3600)
    p.add_argument("--boot-only", action="store_true",
                   help="reuse the installed disk from a previous run")
    args = p.parse_args()
    workdir = args.workdir
    os.makedirs(workdir, exist_ok=True)
    t0 = time.time()
    if args.boot_only:
        disk = os.path.join(workdir, "disk.qcow2")
        firmware = (args.ovmf_code, os.path.join(workdir, "OVMF_VARS.fd"))
    else:
        disk, firmware = install(args, workdir)
    failures = boot(args, workdir, disk, firmware)
    log(("ok" if not failures else "FAIL: " + "; ".join(failures)) + f" ({int(time.time() - t0)} s)")
    sys.exit(0 if not failures else 1)


if __name__ == "__main__":
    main()
