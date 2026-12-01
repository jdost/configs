from cfgtools.files import normalize
from cfgtools.hooks import after
from cfgtools.system.arch import Pacman
from cfgtools.system.systemd import UserService, ensure_service

NAME = normalize(__name__)

packages = {
    Pacman("calf"),
    Pacman("easyeffects"),
    Pacman("lsp-plugins-lv2"),
}
files = [
    UserService(f"{NAME}/easyeffects.service"),
]


@after
def enable_easyeffects_service() -> None:
    ensure_service("easyeffects", user=True)
