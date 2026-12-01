import utils.docker
import utils.homebin
from cfgtools.files import UserBin, XDGConfigFile, normalize

NAME = normalize(__name__)

files = {
    UserBin(f"{NAME}/wrapper.sh", "omp"),
    UserBin(f"{NAME}/wrapper.sh", "pi"),
}
