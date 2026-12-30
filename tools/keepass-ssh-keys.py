#!/usr/bin/env python3
"""keepass-ssh-keys.py: the SSH keys KeePassXC's agent loads, as files.

    keepassxc-cli export -f xml DB.kdbx | python3 tools/keepass-ssh-keys.py ~/.ssh

Reads a KeePassXC XML export on stdin (from a pipe: nothing decrypted is
written but the keys themselves) and writes the private key of every entry
with a KeeAgent.settings attachment (an entry KeePassXC's SSH agent uses)
to DIR, under the attachment's name (id_ed25519, ...), mode 600. Existing
files are left alone and the recycle bin is skipped; when no such entry
is found, every entry with a PEM private key attached is taken. KeePassXC
exports no attachments of entries in the recycle bin: for one of those the
script prints the keepassxc-cli command that copies it from the database.
Prints file names and reasons only. tools/keepass-to-passage.scm copies the passwords; this the keys.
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
    parent = {c: p for p in root.iter() for c in p}

    def path(entry):
        # The entry's path as keepassxc-cli takes it: groups below the root.
        names, g = [title(entry)], parent.get(entry)
        while g is not None and parent.get(g) is not None and parent[g].tag == "Group":
            names.append(g.findtext("Name") or "")
            g = parent[g]
        return "/".join(reversed(names))

    def walk(group):
        if bin_uuid and group.findtext("UUID") == bin_uuid:
            return
        yield from group.iterfind("Entry")
        for g in group.iterfind("Group"):
            yield from walk(g)

    def attachments(entry):
        # An attachment is a reference into Meta/Binaries, or (in some
        # exports) its base64 content inline.
        files = {}
        for b in entry.iterfind("Binary"):
            value = b.find("Value")
            if value is None:
                continue
            if value.get("Ref") is not None:
                if value.get("Ref") in binaries:
                    files[b.findtext("Key")] = binaries[value.get("Ref")]
                else:
                    # KeePassXC exports no attachments of entries in the
                    # recycle bin; the database itself still has them.
                    print(f"{path(entry)}: KeePassXC's export lacks its attachment "
                          f"{b.findtext('Key')} (is the entry in the recycle bin?). Restore it, "
                          f"or copy it straight from the database:\n"
                          f"  keepassxc-cli attachment-export --stdout DB.kdbx "
                          f"'{path(entry)}' '{b.findtext('Key')}' > {os.path.join(out, b.findtext('Key'))}",
                          file=sys.stderr)
            elif value.text:
                data = base64.b64decode(value.text)
                files[b.findtext("Key")] = gzip.decompress(data) if data[:2] == b"\x1f\x8b" else data
        return files

    def title(entry):
        return next((s.findtext("Value") for s in entry.iterfind("String")
                     if s.findtext("Key") == "Title"), "?")

    os.makedirs(out, mode=0o700, exist_ok=True)
    written = 0
    entries = list(walk(root.find("./Root/Group")))
    agent = [e for e in entries if any(b.findtext("Key") == "KeeAgent.settings" for b in e.iterfind("Binary"))]
    if not agent:
        # Not where expected (the recycle bin?): any entry with an attachment
        # that is a private key.
        print("no entry with KeeAgent.settings outside the recycle bin; looking at every "
              "entry for a private key", file=sys.stderr)
        agent = [e for e in root.find("./Root/Group").iter("Entry")
                 if e.find("Binary") is not None]
    seen = set()
    for entry in agent:
        if id(entry) in seen:
            continue
        seen.add(id(entry))
        if parent.get(entry) is not None and parent[entry].tag == "History":
            continue
        files = attachments(entry)
        if not any(v.lstrip().startswith(b"-----BEGIN") for v in files.values()):
            if "KeeAgent.settings" in files:
                print(f"{title(entry)}: no attachment is a PEM private key "
                      f"({', '.join(f'{k}: {v[:12]!r}' for k, v in files.items())})", file=sys.stderr)
            continue
        m = re.search(rb"<AttachmentName>([^<]+)</AttachmentName>", files.get("KeeAgent.settings", b""))
        name = m.group(1).decode() if m else next(
            (k for k, v in files.items() if v.lstrip().startswith(b"-----BEGIN")), None)
        if not name or name not in files:
            name = next(k for k, v in files.items() if v.lstrip().startswith(b"-----BEGIN"))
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
