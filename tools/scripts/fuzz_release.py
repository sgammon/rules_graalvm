"""Coverage-guided checks for release checksum and archive name parsing."""
import sys

import atheris

with atheris.instrument_imports(include=["pin_elide", "ce_release_entries"]):
    from pin_elide import checksum
    from ce_release_entries import _ASSET, _CPU, _OS


@atheris.instrument_func
def test_one_input(data):
    name = "graalvm-ce-25.7.0-elide.8-linux-amd64.tar.gz"
    for payload in (data, b"a" * 64 + b"  " + data, data + b" *" + name.encode()):
        try:
            sha = checksum(payload, name)
        except ValueError:
            continue
        assert bytes.fromhex(sha).hex() == sha and len(sha) == 64
        assert payload.split()[1] in (name.encode(), b"*" + name.encode())
    match = _ASSET.fullmatch(data.decode("latin-1"))
    if match:
        system, cpu = match["platform"].split("-")
        assert system in _OS and cpu in _CPU


if __name__ == "__main__":
    atheris.Setup(sys.argv, test_one_input)
    atheris.Fuzz()
