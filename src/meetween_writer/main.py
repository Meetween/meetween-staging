"""One-command launch of the local writer."""

import argparse
import hashlib
import re
import socket
import threading
import webbrowser

import uvicorn
from filelock import FileLock, Timeout
from platformdirs import user_cache_path

from .app import create_app
from .github import REPOSITORY, STAGING_REPOSITORY, STAGING_SITE, GitHub


def main():
    parser = argparse.ArgumentParser(
        description="Open the MEETWEEN article writer on this computer."
    )
    parser.add_argument(
        "--no-browser",
        action="store_true",
        help="Print the local address without opening a browser.",
    )
    parser.add_argument(
        "--test",
        action="store_true",
        help="Publish to the MEETWEEN test site instead of the real website.",
    )
    parser.add_argument(
        "--repository",
        default=None,
        help="Maintainer option: use a disposable repository for publication testing.",
    )
    parser.add_argument(
        "--site-url",
        default=None,
        help="Public site address for the selected repository.",
    )
    args = parser.parse_args()
    test = args.test or args.repository == STAGING_REPOSITORY
    args.repository = args.repository or (STAGING_REPOSITORY if test else REPOSITORY)
    if not re.fullmatch(r"[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+", args.repository):
        parser.error("Repository must have the form owner/name.")
    cache = user_cache_path("meetween-writer", "Meetween", ensure_exists=True)
    key = hashlib.sha256(args.repository.encode()).hexdigest()[:16]
    lock = FileLock(str(cache / f"{key}.lock"))
    try:
        lock.acquire(timeout=0)
    except Timeout:
        parser.exit(
            message="A writer for this repository is already running. Use its browser window, or stop its terminal before launching another.\n"
        )
    gh = GitHub(args.repository)
    if args.site_url:
        gh.site = args.site_url.rstrip("/")
    elif test:
        gh.site = gh.pages_url(STAGING_SITE)
    else:
        gh.site = "https://www.meetween.eu"
    with socket.socket() as listener:
        listener.bind(("127.0.0.1", 0))
        port = listener.getsockname()[1]
    url = f"http://127.0.0.1:{port}"
    if test:
        print(f"TEST MODE: articles are published to the test site {gh.site}")
    print(
        f"Open MEETWEEN Writer: {url}\nKeep this terminal open. Press Ctrl+C to stop. Drafts are saved locally.",
        flush=True,
    )
    if not args.no_browser:
        timer = threading.Timer(1.5, lambda: webbrowser.open(url))
        timer.daemon = True
        timer.start()
    try:
        uvicorn.run(
            create_app(gh, test=test), host="127.0.0.1", port=port, access_log=False
        )
    finally:
        lock.release()


if __name__ == "__main__":
    main()
