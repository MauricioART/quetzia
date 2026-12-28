"""Synthetic compatibility fixture. Identities are public test vectors."""
import argparse
import contextlib
import hashlib
import json
import os
from pathlib import Path
import sqlite3
import subprocess
import sys
import tempfile
from zipfile import ZipFile

from nacl.exceptions import BadSignatureError, CryptoError
from nacl.public import PrivateKey, SealedBox
from nacl.signing import SigningKey

SYSTEMS = ("windows", "macos", "ubuntu")
SENTINEL = "synthetic credential outside portable data"
MAX_BYTES = 256 * 1024


def wire(value):
    return json.dumps(value, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()


def fixture_seed(purpose, actor):
    return hashlib.sha256(f"quetzia-public-fixture-v1:{purpose}:{actor}".encode()).digest()


def seal(sender, recipient, kind, reference, expiry=200):
    message = {
        "format": 1, "kind": kind, "sender": sender, "recipient": recipient,
        "reference": reference, "expires": expiry, "text": "Evaluación sintética",
    }
    signing = SigningKey(fixture_seed("sign", sender))
    destination = PrivateKey(fixture_seed("box", recipient))
    return SealedBox(destination.public_key).encrypt(bytes(signing.sign(wire(message))))


def verify(payload, sender, recipient, kind, reference, *, revoked=False):
    destination = PrivateKey(fixture_seed("box", recipient))
    author = SigningKey(fixture_seed("sign", sender)).verify_key
    value = json.loads(author.verify(SealedBox(destination).decrypt(payload)))
    expected = {
        "format": 1, "kind": kind, "sender": sender, "recipient": recipient,
        "reference": reference, "expires": 200, "text": "Evaluación sintética",
    }
    if value["expires"] <= 100 or revoked or value != expected:
        raise ValueError("invalid scope")
    return value


def rejected(action, exceptions):
    try:
        action()
    except exceptions:
        return
    raise AssertionError("invalid case was accepted")


def fingerprint(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def snapshot(root, platform):
    source = root / "original.db"
    output = root / "library.db"
    with contextlib.closing(sqlite3.connect(source)) as connection, connection:
        connection.execute("PRAGMA foreign_keys=ON")
        assert connection.execute("PRAGMA journal_mode=WAL").fetchone() == ("wal",)
        connection.executescript("""
            CREATE TABLE revision(id TEXT PRIMARY KEY, value TEXT);
            CREATE TABLE draft(id TEXT PRIMARY KEY, revision TEXT REFERENCES revision(id), value TEXT);
            CREATE TABLE review(id TEXT PRIMARY KEY, status TEXT);
            CREATE TABLE provider(label TEXT PRIMARY KEY, authorized INTEGER);
            INSERT INTO revision VALUES('revision-1', 'published');
            INSERT INTO draft VALUES('draft-1', 'revision-1', 'in progress');
            INSERT INTO review VALUES('review-saved', 'accepted');
            INSERT INTO review VALUES('review-open', 'open');
            INSERT INTO provider VALUES('synthetic provider', 1);
        """)
        assert Path(str(source) + "-wal").stat().st_size > 32
        connection.execute("VACUUM INTO ?", (str(output),))
        connection.execute("UPDATE draft SET value = 'later edit'")
    manifest = {
        "version": 1, "profile": "synthetic-profile", "origin": platform,
        "library": "synthetic-library", "entries": {"library.db": fingerprint(output)},
    }
    return output, manifest


def archive(path, database, manifest, extra=False):
    with ZipFile(path, "w") as package:
        package.write(database, "library.db")
        package.writestr("manifest.json", wire(manifest))
        if extra:
            package.writestr("../escape", "test of path rejection")


def restore(bundle, root, origin, *, profile="synthetic-profile", interrupt=None):
    if bundle.stat().st_size > MAX_BYTES:
        raise ValueError("archive too large")
    active = root / "current"
    candidate = root / "staging"
    replacement = root / "replacement"
    prior = root / "previous"
    with ZipFile(bundle) as package:
        if sorted(package.namelist()) != ["library.db", "manifest.json"]:
            raise ValueError("unexpected archive entries")
        if any(item.file_size > MAX_BYTES for item in package.infolist()):
            raise ValueError("entry too large")
        manifest = json.loads(package.read("manifest.json"))
        if (manifest["version"] != 1 or manifest["profile"] != profile
                or manifest["library"] != "synthetic-library" or manifest["origin"] != origin):
            raise ValueError("unsupported format or foreign library")
        candidate.write_bytes(package.read("library.db"))
    if fingerprint(candidate) != manifest["entries"]["library.db"]:
        raise ValueError("digest mismatch")
    with contextlib.closing(sqlite3.connect(candidate)) as db, db:
        assert db.execute("PRAGMA integrity_check").fetchone() == ("ok",)
        assert list(db.execute("PRAGMA foreign_key_check")) == []
        assert db.execute("SELECT revision, value FROM draft").fetchone() == ("revision-1", "in progress")
        assert db.execute("SELECT status FROM review WHERE id='review-saved'").fetchone() == ("accepted",)
        db.execute("UPDATE review SET status='revalidate' WHERE status='open'")
        db.execute("UPDATE provider SET authorized=0")
    os.replace(candidate, replacement)
    if active.exists():
        prior.write_text(active.read_text())
    next_pointer = root / "current.new"
    next_pointer.write_text("replacement")
    if interrupt == "before":
        os._exit(73)
    os.replace(next_pointer, active)
    if interrupt == "after":
        os._exit(74)
    assert (root / active.read_text()).is_file()


def prepare(out, system):
    out.mkdir(parents=True, exist_ok=True)
    for destination in SYSTEMS:
        sender, recipient = f"{system}-a", f"{destination}-b"
        request = seal(sender, recipient, "request", f"{system}->{destination}")
        reply = seal(f"{system}-b", f"{destination}-a", "reply", f"{destination}->{system}")
        (out / f"{system}-{destination}-request.bin").write_bytes(request)
        (out / f"{system}-{destination}-reply.bin").write_bytes(reply)
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        database, manifest = snapshot(root, system)
        archive(out / f"{system}.zip", database, manifest)
        with ZipFile(out / f"{system}.zip") as package:
            assert SENTINEL.encode() not in package.read("library.db")
    print(f"PASS produce {system}: three requests, three replies, snapshot SQLite {sqlite3.sqlite_version}")


def verify_route(inp, origin, here):
    ciphertext = (inp / f"{origin}-{here}-request.bin").read_bytes()
    sender, recipient = f"{origin}-a", f"{here}-b"
    reference = f"{origin}->{here}"
    verify(ciphertext, sender, recipient, "request", reference)
    backward = (inp / f"{origin}-{here}-reply.bin").read_bytes()
    verify(backward, f"{origin}-b", f"{here}-a", "reply", f"{here}->{origin}")
    rejected(lambda: verify(ciphertext, sender, f"{here}-other", "request", reference), (CryptoError,))
    tampered = ciphertext[:-1] + bytes([ciphertext[-1] ^ 1])
    rejected(lambda: verify(tampered, sender, recipient, "request", reference), (CryptoError,))
    rejected(lambda: verify(ciphertext, f"{origin}-other", recipient, "request", reference), (BadSignatureError,))
    expired = seal(sender, recipient, "request", reference, expiry=100)
    rejected(lambda: verify(expired, sender, recipient, "request", reference), (ValueError,))
    rejected(lambda: verify(ciphertext, sender, recipient, "request", reference, revoked=True), (ValueError,))
    with sqlite3.connect(":memory:") as db:
        db.execute("CREATE TABLE receipt (id TEXT PRIMARY KEY, fingerprint TEXT NOT NULL)")
        reply_digest = hashlib.sha256(backward).hexdigest()
        intake = "INSERT INTO receipt VALUES (?, ?) ON CONFLICT(id) DO NOTHING"
        for _ in range(2):
            db.execute(intake, (reference, reply_digest))
        assert db.execute("SELECT * FROM receipt").fetchall() == [(reference, reply_digest)]
    print(f"PASS protected {origin}->{here}: request/reply, wrong recipient, tampering, wrong signer, expiry, revoked, repeat")


def verify_restore(inp, origin, here):
    with tempfile.TemporaryDirectory() as folder:
        root = Path(folder)
        bundle = inp / f"{origin}.zip"
        restore(bundle, root, origin)
        assert (root / "current").read_text() == "replacement"
        with contextlib.closing(sqlite3.connect(root / "replacement")) as db:
            assert db.execute("SELECT status FROM review WHERE id='review-open'").fetchone() == ("revalidate",)
            assert db.execute("SELECT SUM(authorized) FROM provider").fetchone() == (0,)
        with ZipFile(bundle) as package:
            database = root / "fixture.db"
            database.write_bytes(package.read("library.db"))
            manifest = json.loads(package.read("manifest.json"))
        (root / "current").write_text("original")
        (root / "original").write_text("valid prior")
        rejected(lambda: restore(bundle, root, origin, profile="another-profile"), (ValueError,))
        invalid = root / "invalid.zip"
        archive(invalid, database, {**manifest, "version": 99})
        rejected(lambda: restore(invalid, root, origin), (ValueError,))
        archive(invalid, database, manifest, extra=True)
        rejected(lambda: restore(invalid, root, origin), (ValueError,))
        archive(invalid, database, {**manifest, "entries": {"library.db": "invalid"}})
        rejected(lambda: restore(invalid, root, origin), (ValueError,))
        assert (root / "current").read_text() == "original"
        child = [sys.executable, str(Path(__file__).resolve()), "restore-child", str(bundle), str(root), origin]
        assert subprocess.run([*child, "before"], check=False).returncode == 73
        assert (root / "current").read_text() == "original"
        assert subprocess.run([*child, "after"], check=False).returncode == 74
        assert (root / "current").read_text() == "replacement"
        assert (root / (root / "previous").read_text()).read_text() == "valid prior"
    print(f"PASS restore {origin}->{here}: intact history, open review, provider revoked, profile/version/path/hash rejection, interruption checkpoints")


def main():
    if len(sys.argv) == 6 and sys.argv[1] == "restore-child":
        _, _, bundle, root, origin, interrupt = sys.argv
        restore(Path(bundle), Path(root), origin, interrupt=interrupt)
        raise AssertionError("interruption checkpoint was not reached")
    parser = argparse.ArgumentParser()
    parser.add_argument("action", choices=("prepare", "verify"))
    parser.add_argument("system", choices=SYSTEMS)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--origins", nargs="+", choices=SYSTEMS, default=SYSTEMS)
    args = parser.parse_args()
    if args.action == "prepare":
        prepare(args.folder, args.system)
        return
    for origin in args.origins:
        verify_route(args.folder, origin, args.system)
        verify_restore(args.folder, origin, args.system)


if __name__ == "__main__":
    main()
