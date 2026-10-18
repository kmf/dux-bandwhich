import QtQuick
import qs.Common
import qs.Modules.Plugins

PluginSettings {
    id: root
    pluginId: "dankBandwhich"

    StringSetting {
        settingKey: "binary"
        label: "bandwhich Path"
        description: "Leave empty to find bandwhich in PATH, /home/linuxbrew/.linuxbrew/bin or ~/.linuxbrew/bin"
        placeholder: "bandwhich"
        defaultValue: ""
    }

    SliderSetting {
        settingKey: "maxRows"
        label: "Apps Shown"
        defaultValue: 6
        minimum: 1
        maximum: 20
    }

    SliderSetting {
        settingKey: "maxConnsPerApp"
        label: "Connections per App"
        defaultValue: 3
        minimum: 0
        maximum: 10
    }
}
