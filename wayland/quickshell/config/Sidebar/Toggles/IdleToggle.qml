import qs
import qs.Services
import qs.Sidebar.Toggles

ToggleBase {
    enabled: IdleService.inhibited
    icon: enabled ? "󰒳" : "󰒲"
    onClicked: function () {
        IdleService.inhibited = !IdleService.inhibited;
    }
    visible: Config.enabled("idle")
}
