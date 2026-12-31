// The popup under the date: a month, the travel log and what was missed.
// Scroll or click the arrows for other months.
// It is only as tall as it has to be. Pointing at the days makes room for the fullest one in view.
import QtQuick
import QtQuick.Shapes
import Quickshell

PopupWindow {
    id: root
    property date today
    property int offset: 0              // months from now
    readonly property date first: new Date(today.getFullYear(), today.getMonth() + offset, 1)
    readonly property int lead: (first.getDay() + 6) % 7    // weeks start on Monday
    onVisibleChanged: { moving = false; roomy = false; if (visible) { offset = 0; looked = -1; kept = null; notes.calm = Lines.pick("calm"); settle.restart() } }

    // The window keeps the height it needs at most, and only the face in it moves: resizing a window in every frame flickers
    implicitWidth: 300; implicitHeight: births.y + births.heightOf(Birthdays.most) + travel.height + notes.height
    color: "transparent"
    mask: Region { item: face }         // the rest lets clicks through
    grabFocus: true

    // The travel log: of the day pointed at, else of the one clicked, else of this week, or of the month if turned to another
    property int looked: -1             // the day under the pointer, counted from the first one shown
    property var kept: null             // the date clicked; stays when turning to other months
    readonly property int held: kept ? Math.round((kept - dayAt(0)) / 86400000) : -1     // where it is in this one, if at all
    readonly property var asked: looked >= 0 ? dayAt(looked) : kept
    readonly property date monday: new Date(today.getFullYear(), today.getMonth(), today.getDate() - (today.getDay() + 6) % 7)
    function dayAt(i) { return new Date(first.getFullYear(), first.getMonth(), 1 - lead + i) }

    // Birthdays: of the day pointed at, else of the one clicked, else of today
    readonly property var born: Birthdays.on(asked ?? today)
    // While pointing at days there is room for the fullest one in view, so that nothing moves from day to day
    property bool roomy: false
    property bool moving: false         // it opens at its size; only changes after that are seen
    Timer { id: settle; interval: 50; onTriggered: root.moving = true }
    Timer { id: tidy; interval: 200; onTriggered: root.roomy = false }     // not when only brushing the edge
    readonly property int places: Math.max(...Array.from({ length: 42 }, (_, i) => Birthdays.on(dayAt(i)).length))

    property alias face: face
    property alias travel: travel
    property alias births: births
    Rectangle {
        id: face
        width: parent.width; height: travel.y + travel.height + notes.height
        radius: 16
        color: Theme.panel
        border { width: 2; color: Theme.ring }

        MouseArea {
            id: months
            width: parent.width; height: 262    // the calendar only, not the list below
            property real acc: 0                // touchpads send many small deltas
            onWheel: w => {
                acc += w.angleDelta.y
                if (Math.abs(acc) >= 120) { root.offset += acc > 0 ? -1 : 1; acc = 0 }
            }
        }
        Text {
            x: 24; y: 14
            text: Qt.formatDate(root.first, "MMMM yyyy")
            color: Theme.text
            font { family: Theme.font; pixelSize: 16; weight: Font.Bold }
        }
        Row {
            anchors { right: parent.right; rightMargin: 20 }
            y: 12; spacing: 10
            Repeater {
                model: [{ t: "‹", d: -1 }, { t: "›", d: 1 }]
                Text {
                    required property var modelData
                    text: modelData.t
                    width: 18; horizontalAlignment: Text.AlignHCenter
                    color: Theme.soft
                    font { family: Theme.font; pixelSize: 20; weight: Font.Bold }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.offset += parent.modelData.d }
                }
            }
        }
        Grid {
            x: 31; y: 46
            columns: 7
            HoverHandler { onHoveredChanged: if (hovered) { tidy.stop(); root.roomy = true } else tidy.restart() }
            Repeater {
                model: ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]
                Text {
                    required property string modelData
                    width: 34; height: 24
                    horizontalAlignment: Text.AlignHCenter
                    text: modelData; color: Theme.soft
                    font { family: Theme.font; pixelSize: 11; weight: Font.DemiBold }
                }
            }
            Repeater {
                model: 42
                Rectangle {
                    required property int index
                    readonly property date day: root.dayAt(index)
                    readonly property bool isToday: day.toDateString() === root.today.toDateString()
                    width: 34; height: 29; radius: 14
                    color: isToday ? Theme.tint(0.85, Theme.trainB) : hover.hovered ? Theme.platform : "transparent"
                    border { width: root.held === index ? 1.5 : 0; color: Theme.soft }
                    HoverHandler {
                        id: hover
                        onHoveredChanged: if (hovered) root.looked = index; else if (root.looked === index) root.looked = -1
                    }
                    // Keeps the day in view, birthdays or not; once more: back to today
                    TapHandler { onTapped: root.kept = root.held === index ? null : parent.day }
                    Text {
                        anchors.centerIn: parent
                        text: parent.day.getDate()
                        color: parent.isToday ? Theme.onTrainAt(0.85) : Theme.text
                        opacity: parent.day.getMonth() === root.first.getMonth() ? 1 : 0.3
                        font { family: Theme.font; pixelSize: 13; weight: parent.isToday ? Font.Bold : Font.Medium }
                    }
                }
            }
        }
        Item {                          // the holiday, on such days only
            id: feast
            y: 264; width: parent.width; height: Feasts.title ? 44 : 0
            visible: height > 0
            Rectangle { x: 16; width: parent.width - 32; height: 1; color: Theme.platform }
            Row {
                anchors.centerIn: parent
                spacing: 10
                Loader {
                    anchors.verticalCenter: parent.verticalCenter
                    active: Feasts.motif !== null || Feasts.today === "easter"
                    visible: active
                    sourceComponent: Feasts.motif ? picture : egg
                    Component { id: picture; Motif { n: 0 } }
                    Component { id: egg; Egg { n: 0 } }
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Feasts.title
                    color: Theme.text
                    font { family: Theme.font; pixelSize: 14; weight: Font.DemiBold }
                }
            }
        }
        Item {                          // whose birthday it is, one stop each; a click opens Wikipedia
            id: births
            readonly property int row: 42
            function heightOf(n) { return n ? row * n + 14 : 0 }
            y: feast.y + feast.height; width: parent.width; height: heightOf(root.roomy ? root.places : root.born.length)
            Behavior on height { enabled: root.moving; NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }
            visible: height > 0; clip: true
            Rectangle { x: 16; width: parent.width - 32; height: 1; color: Theme.platform }
            Rectangle { x: 45; y: 29; width: 2; height: births.row * (root.born.length - 1); visible: height > 0; color: Theme.platform }
            Repeater {
                model: root.born
                Item {
                    id: person
                    required property var modelData
                    required property int index
                    readonly property color colour: Birthdays.colour(modelData)
                    readonly property var drawing: Birthdays.drawing(modelData)
                    x: 16; y: 8 + births.row * index; width: births.width - 30; height: births.row
                    Rectangle {
                        x: 30 - width / 2; anchors.verticalCenter: parent.verticalCenter
                        width: Math.max(height, (person.drawing?.width ?? sign.implicitWidth) + 14); height: 34; radius: 17
                        color: Theme.ink
                        border { width: 1.5; color: person.colour }
                        Item {
                            anchors.centerIn: parent
                            width: person.drawing?.width ?? 0; height: 24
                            Repeater {
                                model: person.drawing?.shapes ?? []
                                Shape {
                                    id: shape
                                    required property var modelData
                                    function role(name) { return !name ? "transparent" : name === "ink" ? Theme.ink : person.colour }
                                    anchors.fill: parent
                                    opacity: modelData.alpha ?? 1
                                    preferredRendererType: Shape.CurveRenderer
                                    ShapePath {
                                        fillColor: shape.role(shape.modelData.fill)
                                        strokeColor: shape.role(shape.modelData.stroke)
                                        strokeWidth: shape.modelData.width ?? -1
                                        capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                        PathSvg { path: shape.modelData.d }
                                    }
                                }
                            }
                        }
                        Text {                  // not drawn yet
                            id: sign
                            anchors.centerIn: parent
                            visible: !person.drawing
                            text: person.modelData.sign ?? ""; textFormat: Text.PlainText
                            color: person.colour
                            font { family: Theme.font; pixelSize: 15; weight: Font.DemiBold }
                        }
                    }
                    Column {
                        x: 68; width: parent.width - x; anchors.verticalCenter: parent.verticalCenter
                        Text {
                            width: parent.width
                            text: person.modelData.name; textFormat: Text.PlainText
                            elide: Text.ElideRight
                            color: over.containsMouse ? person.colour : Theme.text
                            font { family: Theme.font; pixelSize: 13; weight: Font.Medium }
                        }
                        Text {
                            text: person.modelData.born.slice(0, 4)
                            color: Theme.soft
                            font { family: Theme.font; pixelSize: 11; weight: Font.Medium }
                        }
                    }
                    MouseArea {
                        id: over
                        anchors.fill: parent
                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: { Quickshell.execDetached(["xdg-open", Birthdays.link(person.modelData)]); root.visible = false }
                    }
                }
            }
        }
        TravelMap {
            id: travel
            y: births.y + births.height; width: parent.width
            label: root.asked ? Qt.formatDate(root.asked, "ddd, d MMMM") : root.offset === 0 ? "This week" : Qt.formatDate(root.first, "MMMM")
            log: !root.visible ? { t: {}, n: 0, most: 0 }
                : root.asked ? Travel.sum(root.asked, 1)
                : root.offset === 0 ? Travel.sum(root.monday, 7)
                : Travel.sum(root.first, new Date(root.first.getFullYear(), root.first.getMonth() + 1, 0).getDate())
        }
        NoteList {
            id: notes
            y: travel.y + travel.height; width: parent.width
        }
    }
}
