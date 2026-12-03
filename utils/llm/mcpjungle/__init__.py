from cfgtools.files import UserBin, XDGConfigFile, normalize
from cfgtools.hooks import after
from cfgtools.system.systemd import UserService

NAME = normalize(__name__)

files = [
    UserBin(f"{NAME}/cli.sh", "mcpjungle"),
    UserService(f"{NAME}/mcpjungle.service"),
    XDGConfigFile(f"{NAME}/docker-compose.yaml", "mcpjungle/docker-compose.yaml"),
]


@after
def populate_env_file() -> None:
    envfile = XDGConfigFile.DIR / "mcpjungle/env"
    if envfile.exists():
        return

    import hashlib
    import random

    pw = hashlib.sha256()
    for i in range(random.randrange(10, 20)):
        pw.update(random.randbytes(128))

    envfile.write_text(f'DB_PASSWORD="{pw.hexdigest()}"\n')
