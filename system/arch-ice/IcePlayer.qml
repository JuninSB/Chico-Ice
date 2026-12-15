/*
ISC License

Copyright (c) 2026 Lucide Icons and Contributors

Permission to use, copy, modify, and/or distribute this software for any
purpose with or without fee is hereby granted, provided that the above
copyright notice and this permission notice appear in all copies.

THE SOFTWARE IS PROVIDED "AS IS" AND THE AUTHOR DISCLAIMS ALL WARRANTIES
WITH REGARD TO THIS SOFTWARE INCLUDING ALL IMPLIED WARRANTIES OF
MERCHANTABILITY AND FITNESS. IN NO EVENT SHALL THE AUTHOR BE LIABLE FOR
ANY SPECIAL, DIRECT, INDIRECT, OR CONSEQUENTIAL DAMAGES OR ANY DAMAGES
WHATSOEVER RESULTING FROM LOSS OF USE, DATA OR PROFITS, WHETHER IN AN
ACTION OF CONTRACT, NEGLIGENCE OR OTHER TORTIOUS ACTION, ARISING OUT OF
OR IN CONNECTION WITH THE USE OR PERFORMANCE OF THIS SOFTWARE.

---

The following Lucide icons are derived from the Feather project:

airplay, alert-circle, alert-octagon, alert-triangle, aperture, arrow-down-circle, arrow-down-left, arrow-down-right, arrow-down, arrow-left-circle, arrow-left, arrow-right-circle, arrow-right, arrow-up-circle, arrow-up-left, arrow-up-right, arrow-up, at-sign, calendar, cast, check, chevron-down, chevron-left, chevron-right, chevron-up, chevrons-down, chevrons-left, chevrons-right, chevrons-up, circle, clipboard, clock, code, columns, command, compass, corner-down-left, corner-down-right, corner-left-down, corner-left-up, corner-right-down, corner-right-up, corner-up-left, corner-up-right, crosshair, database, divide-circle, divide-square, dollar-sign, download, external-link, feather, frown, hash, headphones, help-circle, info, italic, key, layout, life-buoy, link-2, link, loader, lock, log-in, log-out, maximize, meh, minimize, minimize-2, minus-circle, minus-square, minus, monitor, moon, more-horizontal, more-vertical, move, music, navigation-2, navigation, octagon, pause-circle, percent, plus-circle, plus-square, plus, power, radio, rss, search, server, share, shopping-bag, sidebar, smartphone, smile, square, table-2, tablet, target, terminal, trash-2, trash, triangle, tv, type, upload, x-circle, x-octagon, x-square, x, zoom-in, zoom-out

The MIT License (MIT) (for the icons listed above)

Copyright (c) 2013-present Cole Bemis

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.

*/
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtMultimedia
import Qt.labs.folderlistmodel

Rectangle {
    id: root
    required property string playlist
    property bool automatic: false
    property bool playAllowed: true
    property bool pendingPlay: false
    function startIfReady() {
        if (pendingPlay && playAllowed && music.mediaStatus === MediaPlayer.LoadedMedia) {
            pendingPlay=false
            music.play()
        }
    }
    onPlayAllowedChanged: startIfReady()
    property alias volumePercent: level.value
    property alias silenced: output.muted
    function setMusicVolume(percent) {
        level.value = Math.max(0, Math.min(100, percent))
        output.muted = false
    }
    property int track: 0
    readonly property int positionMs: music.position
    readonly property bool playing: music.playing
    readonly property string title: tracks.count && track < tracks.count ? String(tracks.get(track,"fileName")).replace(/\.[^.]+$/, "") : "Sem músicas em " + playlist
    readonly property string imageBase: automatic ? "file:///var/lib/arch-ice-login/media/Waves/" : "file:///var/empty/.cache/arch-ice-main/"
    readonly property string coverUrl: tracks.count ? imageBase + encodeURIComponent(selected || tracks.get(0,"fileName")) + ".jpg" : ""
    property bool started: false
    property string selected: ""
    radius: 19
    color: automatic ? "#98131924" : "#f2151a24"
    border.color: "#35ffffff"
    implicitHeight: 182
    implicitWidth: 350
    function startAt(i) {
        if (!tracks.count) return
        started = true
        track = (i + tracks.count) % tracks.count
        selected = tracks.get(track,"fileName")
        pendingPlay = !playAllowed
        music.source = tracks.folder + "/" + encodeURIComponent(selected)
        if (playAllowed) music.play()
    }
    function moveBy(n) { startAt(track+n) }
    function toggle() {
        if (!playAllowed) return
        if (music.playing) music.pause()
        else if (music.playbackState === MediaPlayer.PausedState) music.play()
        else startAt(track)
    }
    FolderListModel {
        id: tracks
        folder: root.automatic ? "file:///var/lib/arch-ice-login/media/Login" : "file:///var/empty/Músicas/Midea/Main"
        showDirs: false
        sortField: FolderListModel.Name
        caseSensitive: false
        nameFilters: ["*.mp3","*.flac","*.wav","*.ogg","*.opus","*.m4a","*.aac"]
        onCountChanged: refresh.restart()
        onStatusChanged: refresh.restart()
    }
    Timer {
        id: refresh
        interval: 150
        onTriggered: {
            if (!tracks.count) {music.stop();root.track=0;root.started=false;return}
            if (root.automatic && !root.started) {root.startAt(Math.floor(Math.random()*tracks.count));return}
            for (let i=0;i<tracks.count;i++)
                if (tracks.get(i,"fileName") === root.selected) {root.track=i;return}
            root.track=0
        }
    }
    MediaPlayer {
        id: music
        audioOutput: AudioOutput { id: output; volume: root.automatic ? level.value / 100 : Math.pow(level.value / 100, 2) }
        onMediaStatusChanged: {
            if (mediaStatus === MediaPlayer.EndOfMedia) Qt.callLater(() => root.moveBy(1))
            else root.startIfReady()
        }
    }
    function stamp(ms) {
        const seconds = Math.max(0, Math.floor(ms/1000))
        return Math.floor(seconds/60)+":"+String(seconds%60).padStart(2,"0")
    }
    readonly property var icons: ({"skip-forward": "data:image/svg+xml;base64,PHN2ZwogIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIKICB3aWR0aD0iMjQiCiAgaGVpZ2h0PSIyNCIKICB2aWV3Qm94PSIwIDAgMjQgMjQiCiAgZmlsbD0ibm9uZSIKICBzdHJva2U9IiNmNGY3ZmYiCiAgc3Ryb2tlLXdpZHRoPSIyIgogIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIKICBzdHJva2UtbGluZWpvaW49InJvdW5kIgo+CiAgPHBhdGggZD0iTTIxIDR2MTYiIC8+CiAgPHBhdGggZD0iTTYuMDI5IDQuMjg1QTIgMiAwIDAgMCAzIDZ2MTJhMiAyIDAgMCAwIDMuMDI5IDEuNzE1bDkuOTk3LTUuOTk4YTIgMiAwIDAgMCAuMDAzLTMuNDMyeiIgLz4KPC9zdmc+Cg==", "play": "data:image/svg+xml;base64,PHN2ZwogIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIKICB3aWR0aD0iMjQiCiAgaGVpZ2h0PSIyNCIKICB2aWV3Qm94PSIwIDAgMjQgMjQiCiAgZmlsbD0ibm9uZSIKICBzdHJva2U9IiNmNGY3ZmYiCiAgc3Ryb2tlLXdpZHRoPSIyIgogIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIKICBzdHJva2UtbGluZWpvaW49InJvdW5kIgo+CiAgPHBhdGggZD0iTTUgNWEyIDIgMCAwIDEgMy4wMDgtMS43MjhsMTEuOTk3IDYuOTk4YTIgMiAwIDAgMSAuMDAzIDMuNDU4bC0xMiA3QTIgMiAwIDAgMSA1IDE5eiIgLz4KPC9zdmc+Cg==", "skip-back": "data:image/svg+xml;base64,PHN2ZwogIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIKICB3aWR0aD0iMjQiCiAgaGVpZ2h0PSIyNCIKICB2aWV3Qm94PSIwIDAgMjQgMjQiCiAgZmlsbD0ibm9uZSIKICBzdHJva2U9IiNmNGY3ZmYiCiAgc3Ryb2tlLXdpZHRoPSIyIgogIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIKICBzdHJva2UtbGluZWpvaW49InJvdW5kIgo+CiAgPHBhdGggZD0iTTE3Ljk3MSA0LjI4NUEyIDIgMCAwIDEgMjEgNnYxMmEyIDIgMCAwIDEtMy4wMjkgMS43MTVsLTkuOTk3LTUuOTk4YTIgMiAwIDAgMS0uMDAzLTMuNDMyeiIgLz4KICA8cGF0aCBkPSJNMyAyMFY0IiAvPgo8L3N2Zz4K", "pause": "data:image/svg+xml;base64,PHN2ZwogIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIKICB3aWR0aD0iMjQiCiAgaGVpZ2h0PSIyNCIKICB2aWV3Qm94PSIwIDAgMjQgMjQiCiAgZmlsbD0ibm9uZSIKICBzdHJva2U9IiNmNGY3ZmYiCiAgc3Ryb2tlLXdpZHRoPSIyIgogIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIKICBzdHJva2UtbGluZWpvaW49InJvdW5kIgo+CiAgPHJlY3QgeD0iMTQiIHk9IjMiIHdpZHRoPSI1IiBoZWlnaHQ9IjE4IiByeD0iMSIgLz4KICA8cmVjdCB4PSI1IiB5PSIzIiB3aWR0aD0iNSIgaGVpZ2h0PSIxOCIgcng9IjEiIC8+Cjwvc3ZnPgo=", "volume-2": "data:image/svg+xml;base64,PHN2ZwogIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIKICB3aWR0aD0iMjQiCiAgaGVpZ2h0PSIyNCIKICB2aWV3Qm94PSIwIDAgMjQgMjQiCiAgZmlsbD0ibm9uZSIKICBzdHJva2U9IiNmNGY3ZmYiCiAgc3Ryb2tlLXdpZHRoPSIyIgogIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIKICBzdHJva2UtbGluZWpvaW49InJvdW5kIgo+CiAgPHBhdGggZD0iTTExIDQuNzAyYS43MDUuNzA1IDAgMCAwLTEuMjAzLS40OThMNi40MTMgNy41ODdBMS40IDEuNCAwIDAgMSA1LjQxNiA4SDNhMSAxIDAgMCAwLTEgMXY2YTEgMSAwIDAgMCAxIDFoMi40MTZhMS40IDEuNCAwIDAgMSAuOTk3LjQxM2wzLjM4MyAzLjM4NEEuNzA1LjcwNSAwIDAgMCAxMSAxOS4yOTh6IiAvPgogIDxwYXRoIGQ9Ik0xNiA5YTUgNSAwIDAgMSAwIDYiIC8+CiAgPHBhdGggZD0iTTE5LjM2NCAxOC4zNjRhOSA5IDAgMCAwIDAtMTIuNzI4IiAvPgo8L3N2Zz4K", "volume-x": "data:image/svg+xml;base64,PHN2ZwogIHhtbG5zPSJodHRwOi8vd3d3LnczLm9yZy8yMDAwL3N2ZyIKICB3aWR0aD0iMjQiCiAgaGVpZ2h0PSIyNCIKICB2aWV3Qm94PSIwIDAgMjQgMjQiCiAgZmlsbD0ibm9uZSIKICBzdHJva2U9IiNmNGY3ZmYiCiAgc3Ryb2tlLXdpZHRoPSIyIgogIHN0cm9rZS1saW5lY2FwPSJyb3VuZCIKICBzdHJva2UtbGluZWpvaW49InJvdW5kIgo+CiAgPHBhdGggZD0iTTExIDQuNzAyYS43LjcgMCAwIDAtMS4yMDMtLjQ5OEw2LjQxMyA3LjU4N0ExLjQgMS40IDAgMCAxIDUuNDE2IDhIM2ExIDEgMCAwIDAtMSAxdjZhMSAxIDAgMCAwIDEgMWgyLjQxNmExLjQgMS40IDAgMCAxIC45OTcuNDEzbDMuMzgzIDMuMzg0QS43LjcgMCAwIDAgMTEgMTkuMjk4eiIgLz4KICA8cGF0aCBkPSJtMTYuNSAxNC41IDUtNSIgLz4KICA8cGF0aCBkPSJtMTYuNSA5LjUgNSA1IiAvPgo8L3N2Zz4K"})
    component Key: Button {
        required property string glyph
        id: key
        focusPolicy: Qt.NoFocus
        Layout.preferredWidth: 36
        Layout.preferredHeight: 34
        enabled: tracks.count > 0
        background: Rectangle {radius: 16; color: key.hovered ? "#25ffffff" : "transparent"}
        contentItem: Item {
            Image {
                anchors.centerIn: parent
                source: root.icons[key.glyph]
                sourceSize: Qt.size(19,19)
                opacity: key.enabled ? 1 : 0.45
            }
        }
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 3
        RowLayout {
            spacing: 11
            Rectangle {
                width: 38; height: 38; radius: 12; color: "#284cb4ee"
                Image { id: cover; anchors.fill: parent; asynchronous: true; source: root.coverUrl; sourceSize: Qt.size(76,76); fillMode: Image.PreserveAspectCrop }
                Text {visible: cover.status !== Image.Ready; anchors.centerIn: parent; text: "♫"; color: "#afe1ff"; font.pixelSize: 22}
            }
            ColumnLayout {
                spacing: 1
                Text {text: root.playlist + (tracks.count ? "   ·   "+(root.track+1)+" / "+tracks.count : ""); color: "#a9c5db"; font.pixelSize: 11}
                Text {Layout.fillWidth: true; text: music.error !== MediaPlayer.NoError ? "Falha ao ler a faixa" : root.title; textFormat: Text.PlainText; elide: Text.ElideRight; color: "#fafcff"; font.pixelSize: 14; font.weight: Font.Medium}
            }
        }
        RowLayout {
            Layout.fillWidth: true
            spacing: 6
            Text { text: root.stamp(timeline.pressed ? timeline.value : music.position); color:"#c3d7ed"; font.pixelSize: 11 }
            Slider {
                id: timeline
                property bool scrubbing: false
                Accessible.name: "Posição da música"
                focusPolicy: Qt.NoFocus
                Layout.fillWidth: true
                Layout.preferredHeight: 26
                enabled: music.seekable && music.duration > 0
                from: 0
                to: Math.max(1,music.duration)
                live: true
                Binding {
                    target: timeline
                    property: "value"
                    value: music.position
                    when: !timeline.pressed && !timeline.scrubbing
                    restoreMode: Binding.RestoreNone
                }
                onMoved: if (!pressed && enabled) music.position = Math.round(value)
                onPressedChanged: {
                    if (pressed) scrubbing = true
                    else if (scrubbing) {
                        if (enabled) music.position = Math.round(value)
                        scrubbing = false
                    }
                }
                background: Rectangle {
                    x: timeline.leftPadding; y: timeline.height/2-2
                    width: timeline.availableWidth; height: 4; radius: 2; color:"#40ffffff"
                    Rectangle {width: parent.width*timeline.visualPosition; height:4; radius:2; color:"#bfe9ff"}
                }
                handle: Rectangle {
                    width: 11; height: 11; radius: 6; color: "white"
                    x: timeline.leftPadding + timeline.visualPosition*(timeline.availableWidth-width)
                    y: (timeline.height-height)/2
                }
            }
            Text { text: root.stamp(music.duration); color:"#c3d7ed"; font.pixelSize: 11 }
        }
        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: 15
            Key { glyph:"skip-back"; Accessible.name:"Anterior"; onClicked: root.moveBy(-1) }
            Key { glyph: music.playing ? "pause" : "play"; Accessible.name: music.playing ? "Pausar" : "Reproduzir"; onClicked: root.toggle(); background: Rectangle {radius: 17;color:"#417c9ec6"} }
            Key { glyph:"skip-forward"; Accessible.name:"Próxima"; onClicked: root.moveBy(1) }
        }
        RowLayout {
            Key {glyph: output.muted ? "volume-x" : "volume-2"; Accessible.name:"Silenciar ou ativar som"; onClicked: output.muted = !output.muted}
            Slider {
                id: level
                Layout.fillWidth: true
                focusPolicy: Qt.NoFocus
                Accessible.name: "Volume da música"
                Layout.preferredHeight: 28
                from: 0
                to: 100
                stepSize: 1
                live: true
                value: root.automatic ? 25 : 74
                onMoved: output.muted = false
                background: Rectangle {
                    x: level.leftPadding; y: level.height/2-2; width: level.availableWidth; height: 4; radius: 2; color:"#40ffffff"
                    Rectangle {width: parent.width*level.visualPosition; height:4; radius:2; color:"#97d9ff"}
                }
                handle: Rectangle {width:12;height:12;radius:6;color:"white";x:level.leftPadding+level.visualPosition*(level.availableWidth-width);y:level.height/2-6}
            }
            Text {text: (output.muted ? 0 : Math.round(level.value)) + "%"; color:"#deeaff";font.pixelSize:12}
        }
    }
}
