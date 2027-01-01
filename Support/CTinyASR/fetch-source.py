"""Fetch pinned TinyASR source and headers without downloading the model repository."""
import sys
from concurrent.futures import ThreadPoolExecutor
from functools import partial
from pathlib import Path
from urllib.request import urlopen

REVISION = "82df8aaa266baacd80f54f80459028dd24e55b31"
BASE_URL = f"https://raw.githubusercontent.com/dkaraush/tinyasr/{REVISION}"
FILES = (
    "Cargo.toml", "LICENSE", "README.md", "include/tinyasr.h",
    "src/compat.rs", "src/context.rs", "src/fbank.rs", "src/ffi.rs",
    "src/file.rs", "src/kernels.rs", "src/lib.rs", "src/lid/ffi.rs",
    "src/lid/gemm.rs", "src/lid/mod.rs", "src/model.rs", "src/no_std_runtime.rs",
    "src/onnx.rs", "src/par.rs", "src/pool.rs", "src/session.rs", "src/text.rs",
    "src/tinypar.rs", "src/vad.rs", "src/zapformer.rs",
)


def fetch(destination, name):
    target = destination / name
    target.parent.mkdir(parents=True, exist_ok=True)
    with urlopen(f"{BASE_URL}/{name}", timeout=30) as response:
        target.write_bytes(response.read())


if __name__ == "__main__":
    destination = Path(sys.argv[1])
    with ThreadPoolExecutor(max_workers=6) as executor:
        list(executor.map(partial(fetch, destination), FILES))
