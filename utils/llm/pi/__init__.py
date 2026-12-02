import utils.docker
import utils.homebin
from cfgtools.files import XDG_CONFIG_HOME, UserBin, XDGConfigFile, normalize
from utils.dropbox import EncryptedFile

NAME = normalize(__name__)

files = {
    UserBin(f"{NAME}/wrapper.sh", "omp"),
    UserBin(f"{NAME}/wrapper.sh", "pi"),
    EncryptedFile("credentials/pi-agent.env.gpg", XDG_CONFIG_HOME / "pi-agent/.env"),
}
