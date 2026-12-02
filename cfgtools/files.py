import os
import struct
import subprocess
import tempfile
import urllib
from pathlib import Path
from typing import Optional, Union

HOME = Path.home()
BASE = Path(__file__).resolve().parent.parent
XDG_CONFIG_HOME = Path(os.environ.get("XDG_CONFIG_HOME", HOME / ".config"))

registered_files = set()
InputType = Union[Path, str]


def convert_loc(p: InputType) -> Path:
    if not isinstance(p, Path):
        p = Path(p)

    return p if p.is_absolute() else BASE / p


def normalize(n: str) -> str:
    return n.replace(".", "/")


def basename(n: str) -> str:
    return n.split("/")[-1]


class LocalConflict(Exception):
    def __init__(self, conflicting_path: Path):
        super().__init__(
            f"{conflicting_path} already exists and is not the correct type."
        )


class RegisteredFileAction:
    def __init__(self):
        registered_files.add(self)

    def __repr__(self) -> str:
        return str(self.__class__)


class File(RegisteredFileAction):
    """Basic symlinked file definition, you probably want one of the more
    specialized options defined in here.
    """

    src: Path
    dst: Path
    force: bool = False

    def __init__(self, src: InputType, dst: InputType, force: bool = False):
        """
        Definition of the desired symlink:
            {src} -> {dst}

        and setting `force` will destroy the existing file if it exists.
        """
        self.src = convert_loc(src)
        self.dst = convert_loc(dst)
        self.force = force

        super().__init__()

    def dry_run(self) -> None:
        if not self.src.exists():
            # There is no file to be symlinked, probably a typo
            raise FileNotFoundError(self.src)

        if self.dst.exists():
            if self.dst.resolve() == self.src:
                # noop - symlink already exists
                return
            elif not self.force:
                raise LocalConflict(self.dst)
        elif self.dst.is_symlink():
            print(f"$ rm {self.dst}")

        if not self.dst.parent.exists():
            print(f"$ mkdir -p {self.dst.parent}")

        print(f"$ ln -s {self.src} {self.dst}")

    def apply(self) -> None:
        if not self.src.exists():
            # There is no file to be symlinked, probably a typo
            raise FileNotFoundError(self.src)

        if self.dst.exists():
            if self.dst.resolve() == self.src:
                # noop - symlink already exists
                return

            if self.force:
                # we want to override anything there with this symlink
                self.dst.unlink()
            else:
                raise LocalConflict(self.dst)
        elif self.dst.is_symlink():
            # `.exists` will return True for symlinks with a valid target, but
            #   will be False for bad symlinks, but they will still be symlinks
            #   so this branch of the conditional is if it is a symlink but it
            #   does not have a valid target, so we want to remove the bad ref
            #   and create a new one
            print(f"Removing bad symlink: {self.dst}")
            self.dst.unlink()

        if not self.dst.parent.exists():
            print(f"Creating parent directory: {self.dst.parent}")
            self.dst.parent.mkdir(parents=True)

        try:
            self.dst.symlink_to(self.src)
            print(f"Symlink: {self.src} -> {self.dst}")
        except PermissionError:
            print(f"Symlink (as root): {self.src} -> {self.dst}")
            subprocess.run(["sudo", "ln", "-s", str(self.src), str(self.dst)])

    def __repr__(self) -> str:
        return f"{self.__class__} {self.src} -> {self.dst}"


class EnvironmentFile(File):
    """User environment file, this file should set environment variables
    for the user's session.
    """

    def __init__(self, src_name: str, name: Optional[str] = None):
        dst_name = name if name else basename(src_name)
        super().__init__(
            src=(BASE / src_name / "environment"),
            dst=(HOME / ".local/environment" / dst_name),
        )


class UserProfile(File):
    """User profile module, this file will be loaded as part of the general
    "profile" stage for shells/systems.
    """

    DIR = HOME / ".local/profile.d"

    def __init__(self, src_name: str, name: Optional[str] = None):
        dst_name = name if name else src_name
        super().__init__(
            src=(BASE / src_name / "profile"),
            dst=(self.DIR / dst_name),
        )


class UserBin(File):
    """User executable/bin definition, this file will end up in the user's
    $PATH.
    """

    DIR = HOME / ".local/bin"

    def __init__(self, src: InputType, name: str):
        """Put the `{src}` file in the user's path under the {name} value."""
        super().__init__(src=src, dst=(UserBin.DIR / name))


class XDGConfigFile(File):
    DIR = XDG_CONFIG_HOME

    def __init__(self, src: InputType, tgt: Optional[str] = None):
        # dst = f"{tgt}/{Path(src).name}" if tgt else src
        dst = tgt if tgt else src
        super().__init__(src=src, dst=self.DIR / dst)


class XinitRC(File):
    DIR = XDG_CONFIG_HOME / "xorg/xinitrc.d"

    def __init__(self, name: str, priority: int = 99):
        basename = name.split("/")[-1]
        super().__init__(
            src=(BASE / name / "xinitrc"),
            dst=(self.DIR / f"{priority}-{basename}"),
        )


class DesktopEntry(File):
    DIR = HOME / ".local/share/applications"

    def __init__(self, src: str, name: Optional[str] = None):
        filename = name if name else Path(src).name
        if not filename.endswith(".desktop"):
            filename = f"{filename}.desktop"
        super().__init__(src=src, dst=(DesktopEntry.DIR / filename))


class Folder(RegisteredFileAction):
    UNSET_PERMISSIONS = -1
    MASK = 0o777

    def __init__(self, location: Path, permissions: int = UNSET_PERMISSIONS):
        self.location = location
        self.permissions = permissions

        super().__init__()

    @property
    def mod(self) -> int:
        return self.location.stat().st_mode & self.MASK

    def dry_run(self) -> None:
        if self.location.exists() and not self.location.is_dir():
            raise LocalConflict(self.location)

        if not self.location.is_dir():
            print(f"$ mkdir -p {self.location}")

        if self.permissions == Folder.UNSET_PERMISSIONS:
            return

        if self.location.exists():
            if self.mod != self.permissions:
                print(f"$ chmod {self.permissions} {self.location}")

    def apply(self) -> None:
        if self.location.exists() and not self.location.is_dir():
            raise LocalConflict(self.location)

        if not self.location.is_dir():
            self.location.mkdir(parents=True)

        if self.permissions == Folder.UNSET_PERMISSIONS:
            return

        if self.mod != self.permissions:
            self.location.chmod(self.permissions)

    def __repr__(self) -> str:
        if self.permissions != Folder.UNSET_PERMISSIONS:
            return f"{self.__class__} {self.location} ({self.permissions})"
        return f"{self.__class__} {self.location}"


class Icon(RegisteredFileAction):
    """Icon downloaded from a URL and installed into the system hicolor theme:
        {DIR}/{W}x{H}/{category}/{name}.png   (PNG, size read from the header)
        {DIR}/scalable/{category}/{name}.svg  (SVG)

    The format is detected from the downloaded content, not the URL. Only PNG
    and SVG are supported, as those are what the icon theme spec expects.
    """

    DIR = Path("/usr/share/icons/hicolor")
    PNG_MAGIC = b"\x89PNG\r\n\x1a\n"
    TIMEOUT = 30

    def __init__(
        self,
        name: str,
        url: str,
        size: Optional[int] = None,
    ):
        """
        Install the icon at `url` as `{name}`. `size` overrides the pixel size
        detected from a PNG (ignored for SVG). `category` is the icon theme
        context directory ("apps", "mimetypes", ...). Setting `force` will
        overwrite an existing, different icon.
        """
        self.url = url
        # allow `name` to include the extension, the real one is detected
        self.name = name
        self.size = size

        super().__init__()

    def fetch(self) -> bytes:
        with urllib.request.urlopen(self.url, timeout=self.TIMEOUT) as resp:
            return resp.read()

    def destination(self, data: bytes) -> Path:
        """Determine the install path from the content of the icon."""
        if data.startswith(self.PNG_MAGIC):
            # 8 byte signature, 4 byte length, "IHDR", then width/height as
            #   big-endian uint32s
            if data[12:16] != b"IHDR" or len(data) < 24:
                raise ValueError(f"{self.url} is a malformed PNG")
            width, height = struct.unpack(">II", data[16:24])
            if self.size is None:
                if width != height:
                    raise ValueError(
                        f"{self.url} is not square ({width}x{height}), "
                        "icon sizes must be square"
                    )
                size = width
            else:
                size = self.size
            return self.DIR / f"{size}x{size}" / "apps" / f"{self.name}.png"

        if b"<svg" in data[:4096]:
            return self.DIR / "scalable" / "apps" / f"{self.name}.svg"

        raise ValueError(f"{self.url} is not a PNG or SVG file")

    def dry_run(self) -> None:
        data = self.fetch()
        dst = self.destination(data)

        if dst.exists():
            if dst.read_bytes() == data:
                # noop - icon already installed
                return

            raise LocalConflict(dst)

        print(f"$ curl -o {dst} {self.url}")

    def apply(self) -> None:
        data = self.fetch()
        dst = self.destination(data)

        if dst.exists():
            if dst.read_bytes() == data:
                # noop - icon already installed
                return

            raise LocalConflict(dst)

        try:
            dst.parent.mkdir(parents=True, exist_ok=True)
            dst.write_bytes(data)
            dst.chmod(0o644)
            print(f"Icon: {self.url} -> {dst}")
        except PermissionError:
            print(f"Icon (as root): {self.url} -> {dst}")
            with tempfile.NamedTemporaryFile(suffix=dst.suffix) as tmp:
                tmp.write(data)
                tmp.flush()
                subprocess.run(
                    ["sudo", "install", "-D", "-m", "644", tmp.name, str(dst)],
                    check=True,
                )

    def __repr__(self) -> str:
        return f"{self.__class__} {self.url} -> {self.DIR}/.../{self.name}"


def setup(dry_run: bool = False) -> None:
    global registered_files
    for file in registered_files:
        if dry_run:
            file.dry_run()
        else:
            file.apply()
