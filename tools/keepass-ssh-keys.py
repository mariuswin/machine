#!/usr/bin/env python3
"""keepass-ssh-keys.py: the SSH keys KeePassXC's agent loads, as files.

    keepassxc-cli export -f xml DB.kdbx | python3 tools/keepass-ssh-keys.py ~/.ssh

Reads a KeePassXC XML export on stdin (from a pipe: nothing decrypted is
written but the keys themselves) and writes the private key of every entry
with a KeeAgent.settings attachment (an entry KeePassXC's SSH agent uses)
to DIR, under the attachment's name (id_ed25519, ...), mode 600. Existing
files are left alone and the recycle bin is skipped. Prints file names
only. tools/keepass-to-passage.scm copies the passwords; this the keys.
"""
import base64
import gzip
import os
import re
import sys
import xml.etree.ElementTree as ET


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    out = sys.argv[1]
    root = ET.parse(sys.stdin).getroot()
    binaries = {}
    for b in root.iterfind("./Meta/Binaries/Binary"):
        data = base64.b64decode(b.text or "")
        if b.get("Compressed") == "True":
            data = gzip.decompress(data)
        binaries[b.get("ID")] = data
    bin_uuid = root.findtext("./Meta/RecycleBinUUID") or ""

    def walk(group):
        if bin_uuid and group.findtext("UUID") == bin_uuid:
            return
        yield from group.iterfind("Entry")
        for g in group.iterfind("Group"):
            yield from walk(g)

    os.makedirs(out, mode=0o700, exist_ok=True)
    written = 0
    for entry in walk(root.find("./Root/Group")):
        files = {}
        for b in entry.iterfind("Binary"):
            value = b.find("Value")
            if value is not None and value.get("Ref") in binaries:
                files[b.findtext("Key")] = binaries[value.get("Ref")]
        if "KeeAgent.settings" not in files:
            continue
        m = re.search(rb"<AttachmentName>([^<]+)</AttachmentName>", files["KeeAgent.settings"])
        name = m.group(1).decode() if m else next(
            (k for k, v in files.items() if v.lstrip().startswith(b"-----BEGIN")), None)
        if not name or name not in files:
            title = next((s.findtext("Value") for s in entry.iterfind("String")
                          if s.findtext("Key") == "Title"), "?")
            print(f"{title}: no key attachment found", file=sys.stderr)
            continue
        name = os.path.basename(name) or "id_key"
        path = os.path.join(out, name)
        if os.path.exists(path):
            print(f"{path} exists, left alone")
            continue
        fd = os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600)
        with os.fdopen(fd, "wb") as f:
            f.write(files[name])
        print(f"wrote {path}")
        written += 1
    print(f"{written} SSH key(s) written")


if __name__ == "__main__":
    main()
