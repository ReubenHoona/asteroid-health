/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import QtQuick
import org.asteroid.controls

import "../theme"

/*
 * One metric of the Health list (health-fitness-02): the metric's icon and name, its value with
 * the unit and a subtitle, all in the metric's category colour (FITNESS, HEALTH or WELLNESS,
 * health-fitness-20), on a Material 3 card. A tap opens the metric's detail page.
 */
Card {
    id: metric
    property string title: ""
    property string iconName: ""
    property string value: ""
    property string unit: ""
    property string subtitle: ""
    // "fitness", "health" or "wellness"
    property string category: "fitness"
    readonly property var tones: HealthPalette.category(category)
    // the value is text, not a number (a night's "7 hr 12 min"): a smaller type
    property bool textValue: false
    // a ring round the icon, the share of a goal (0..1; stock's Sleep card: the time asleep against the sleep goal,
    // aarf.java g(): vhw); below 0: none
    property real progress: -1
    // R19 PH-W3: instead of the ring, stock's range arc (RangeArcUiModel D/vhz.java; DiscreteSegmentedArcUiModel
    // D/vhv.java), as D/pqs.java draws it: the segments share 288 degrees from 126 (the gap at the bottom; pqs.java:18-19,
    // :472), a small gap between them (stock's 0.048 of the sweep at each inner end less its round caps, at our ring's
    // size), each lit (true) in segmentColor, else stock's track (surfaceContainerHigh: D/twc.java:76, tul.aY().r); at
    // `marker` (0..1 along the arc, below 0: none) a white dot with the card's colour cut round it (pqs.java:573-574:
    // 7 dp, 2 dp each side, on stock's 22 dp radius; ours 5 dp on the ring's). Empty: none
    property var segments: []
    property color segmentColor: tones.main
    property real marker: -1
    // the icon's colour (a range arc tints its icon in the arc's colour: pqs.java b())
    property color iconColor: tones.main
    // R19 PH-W3: stock's badge type of the card (TodayBadgeTypeUiModel): the subtitle drawn as a chip in the badge's
    // colours (vaa.y, D/vaa.java:3191-3241: a 10 dp rounded rectangle, 4 dp each side; HealthPalette.badge; R19 PH-W2:
    // DEFAULT, GOAL_MET and the sleep bands too); "": plain text
    property string badge: ""
    readonly property var badgeColors: HealthPalette.badge(badge)

    spacing: Theme.dp(2)
    Accessible.name: title + " " + value + " " + unit + " " + subtitle

    Row {
        id: head
        width: parent.width
        spacing: Theme.space.s
        Item {
            id: glyph
            objectName: "cardIcon"
            readonly property int count: metric.segments ? metric.segments.length : 0
            readonly property real gap: 6.8
            readonly property real radius: width / 2 - Theme.dp(1)
            width: metric.progress >= 0 || count > 0 ? Theme.size.iconSmall + Theme.dp(8) : Theme.size.iconSmall
            height: width
            anchors.verticalCenter: parent.verticalCenter
            Icon {
                anchors.centerIn: parent
                name: metric.iconName
                color: metric.iconColor
                width: Theme.size.iconSmall
                height: width
            }
            ProgressArc {
                visible: metric.progress >= 0 && glyph.count === 0
                anchors.fill: parent
                strokeWidth: Theme.dp(2)
                color: HealthPalette.track
                sweepAngle: 360
            }
            ProgressArc {
                objectName: "cardRing"
                visible: metric.progress > 0 && glyph.count === 0
                anchors.fill: parent
                strokeWidth: Theme.dp(2)
                color: metric.tones.main
                sweepAngle: 360 * Math.min(1, Math.max(0, metric.progress))
            }
            Repeater {
                model: glyph.count
                ProgressArc {
                    readonly property real span: 288 / glyph.count
                    objectName: "cardSegment" + index
                    anchors.fill: parent
                    strokeWidth: Theme.dp(2)
                    color: metric.segments[index] ? metric.segmentColor : Theme.color.surfaceContainerHigh
                    startAngle: 126 + index * span + (index > 0 ? glyph.gap / 2 : 0)
                    sweepAngle: span - (index > 0 ? glyph.gap / 2 : 0) - (index < glyph.count - 1 ? glyph.gap / 2 : 0)
                }
            }
            // the marker: the card's colour cut round a white dot, on the ring
            Rectangle {
                id: cut
                objectName: "cardMarkerCut"
                readonly property real angle: (126 + 288 * Math.min(1, Math.max(0, metric.marker))) * Math.PI / 180
                visible: glyph.count > 0 && metric.marker >= 0
                width: dot.width + Theme.dp(2)
                height: width
                radius: width / 2
                color: metric.containerColor
                x: glyph.width / 2 + glyph.radius * Math.cos(angle) - width / 2
                y: glyph.height / 2 + glyph.radius * Math.sin(angle) - height / 2
                Rectangle {
                    id: dot
                    objectName: "cardMarker"
                    visible: cut.visible
                    anchors.centerIn: parent
                    width: Theme.dp(5)
                    height: width
                    radius: width / 2
                    color: HealthPalette.rangeMarker
                }
            }
        }
        Label {
            width: parent.width - glyph.width - parent.spacing
            anchors.verticalCenter: parent.verticalCenter
            text: metric.title
            role: "labelMedium"
            color: metric.tones.main
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }
    Row {
        spacing: Theme.dp(3)
        Label {
            id: valueLabel
            // a text value (a state such as "Wear to sleep 3 more times") wraps within the card
            width: metric.textValue ? Math.min(implicitWidth, head.width) : implicitWidth
            wrapMode: metric.textValue ? Text.Wrap : Text.NoWrap
            maximumLineCount: 2
            text: metric.value
            role: metric.textValue ? "titleMedium" : "numeralExtraSmall"
            color: metric.tones.main
            font.features: Theme.tabularNumerals
        }
        Label {
            visible: text !== ""
            anchors.baseline: valueLabel.baseline
            text: metric.unit
            role: "bodyMedium"
            color: HealthPalette.label
        }
    }
    Label {
        objectName: "cardSubtitle"
        width: parent.width
        visible: text !== "" && !metric.badgeColors
        text: metric.subtitle
        role: "bodySmall"
        color: Theme.color.onSurfaceVariant
        wrapMode: Text.Wrap
        maximumLineCount: 2
    }
    // the subtitle as a chip (R19 PH-W3: the heart rate zone)
    Rectangle {
        objectName: "cardBadge"
        visible: metric.subtitle !== "" && !!metric.badgeColors
        width: Math.min(parent.width, chipText.implicitWidth + 2 * Theme.dp(4))
        height: chipText.height
        radius: Theme.dp(10)
        color: metric.badgeColors ? metric.badgeColors.bg : "transparent"
        Label {
            id: chipText
            objectName: "cardBadgeText"
            x: Theme.dp(4)
            width: parent.width - 2 * Theme.dp(4)
            text: metric.subtitle
            role: "bodySmall"
            color: metric.badgeColors ? metric.badgeColors.fg : Theme.color.onSurfaceVariant
            elide: Text.ElideRight
            maximumLineCount: 1
        }
    }
}
