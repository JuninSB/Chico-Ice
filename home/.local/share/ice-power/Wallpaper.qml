import QtQuick
import QtQuick.Dialogs
import QtCore
FileDialog {
    title: "Papel de parede do Hyprland"
    currentFolder: StandardPaths.writableLocation(StandardPaths.PicturesLocation)
    nameFilters: ["Imagens (*.jpg *.jpeg *.png *.webp *.JPG *.JPEG *.PNG *.WEBP)"]
    Component.onCompleted: open()
    onRejected: Qt.quit()
    onAccepted: {console.log("ICEPATH:" + decodeURIComponent(selectedFile.toString().slice(7))); Qt.quit()}
}
