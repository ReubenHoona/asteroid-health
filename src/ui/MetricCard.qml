/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import QtQuick
import QtQuick.Shapes
import org.asteroid.controls

import "../data/HealthFormat.js" as Format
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
    // stock's goal arc round the icon (R22-C, HealthFormat.goalArc: GoalArcUiModel D/vhw.java): the value over its goal,
    // not capped (stock's Sleep card: the time asleep against the sleep goal, aarf.java g(): vhw); below 0: none
    property real progress: -1
    // R22-C: stock's score arc instead (ScoreArcUiModel D/via.java): the same arc, the progress capped at 1, no badge
    property bool scoreArc: false
    // R22-C: the goal and score arcs' colours (HealthPalette.goalArc, goalArcTrack, goalArcOver: stock's primaryDim, at
    // 24 % for the track, tertiaryDim past the goal)
    property color arcColor: HealthPalette.goalArc
    property color trackColor: HealthPalette.goalArcTrack
    property color arcOverColor: HealthPalette.goalArcOver
    // R22-C (R19-C days): the segments below are stock's discrete segmented arc (HealthFormat.discreteSegments:
    // DiscreteSegmentedArcUiModel D/vhv.java, the goal arc's frame, unlit segments in trackColor, a check at the bottom
    // once all are lit) instead of a range arc
    property bool discrete: false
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
    // R25-F (R19-C traces): stock's Loading state of the arc (vdf "Loading": D/vdu.java d()): no ring, the icon in
    // arcColor and an endless comet round it (HealthFormat.loadingArc); it turns only while the card is on a shown,
    // active window
    property bool loading: false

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
            // R22-C: the goal or score arc's parts (HealthFormat.goalArc), null without one
            readonly property var goal: !metric.loading && metric.progress >= 0 && count === 0
                                        ? Format.goalArc(metric.scoreArc ? Math.min(1, metric.progress) : metric.progress,
                                                         Format.goalArcHole())
                                        : null
            readonly property var discreteParts: metric.discrete ? Format.discreteSegments(count, Format.discreteGap()) : []
            function toneColor(tone) {
                return tone === "track" ? metric.trackColor : tone === "over" ? metric.arcOverColor : metric.arcColor
            }
            width: metric.loading || metric.progress >= 0 || count > 0 ? Theme.size.iconSmall + Theme.dp(8)
                                                                        : Theme.size.iconSmall
            // the ring is the top square; a badge in the gap at its bottom hangs below it (stock: D/spu.java I(),
            // D/mxq.java cX()), and the value row starts under it
            height: arcBadge.visible ? Math.max(width, arcBadge.y + arcBadge.height) : width
            Icon {
                x: (glyph.width - width) / 2
                y: x
                name: metric.iconName
                // (loading: stock's icon in the arc's colour, D/vdu.java:1203 rvm.bN(.., j))
                color: metric.loading ? metric.arcColor : metric.iconColor
                width: Theme.size.iconSmall
                height: width
            }
            // R25-F (R19-C traces): the Loading comet (D/vdu.java d(), D/cry.java case 4; HealthFormat.loadingArc):
            // round-capped at its head, in pieces of the sweep gradient's opacity, on the ring of our arcs
            Item {
                id: spinner
                objectName: "cardLoading"
                readonly property int pieces: 12
                readonly property bool spinning: visible && Qt.application.state === Qt.ApplicationActive
                // 0..1 of the period (Format.LOADING_PERIOD_MS)
                property real phase: 0
                readonly property var arc: Format.loadingArc(phase)
                readonly property var parts: Format.loadingPieces(arc, pieces)
                readonly property real stroke: Theme.dp(2)
                readonly property real ringRadius: width / 2 - stroke / 2
                visible: metric.loading
                width: glyph.width
                height: width
                NumberAnimation on phase {
                    running: spinner.spinning
                    from: 0
                    to: 1
                    duration: Format.LOADING_PERIOD_MS
                    loops: Animation.Infinite
                }
                Repeater {
                    model: spinner.pieces
                    Shape {
                        objectName: "cardLoadingPiece" + index
                        readonly property var part: spinner.parts[index]
                        anchors.fill: parent
                        visible: part.alpha > 0.001
                        ShapePath {
                            strokeWidth: spinner.stroke
                            strokeColor: Qt.rgba(metric.arcColor.r, metric.arcColor.g, metric.arcColor.b,
                                                 metric.arcColor.a * part.alpha)
                            fillColor: "transparent"
                            capStyle: ShapePath.FlatCap
                            PathAngleArc {
                                centerX: spinner.width / 2
                                centerY: spinner.height / 2
                                radiusX: spinner.ringRadius
                                radiusY: spinner.ringRadius
                                startAngle: part.from
                                sweepAngle: Math.max(0.01, part.sweep)
                            }
                        }
                    }
                }
                // the head's round cap
                Rectangle {
                    objectName: "cardLoadingHead"
                    readonly property real angle: spinner.arc.headAngle * Math.PI / 180
                    width: spinner.stroke
                    height: width
                    radius: width / 2
                    color: metric.arcColor
                    opacity: Format.loadingAlpha(spinner.arc, spinner.arc.headAngle)
                    x: spinner.width / 2 + spinner.ringRadius * Math.cos(angle) - width / 2
                    y: spinner.height / 2 + spinner.ringRadius * Math.sin(angle) - height / 2
                }
            }
            // the rest of a goal arc: the track below the goal, the arc's colour past it (stock: cG's clip round the
            // progress's end, then cL)
            ProgressArc {
                objectName: "cardTrack"
                readonly property var part: glyph.goal ? glyph.goal.rest : null
                visible: part !== null
                width: glyph.width
                height: width
                strokeWidth: Theme.dp(2)
                color: part ? glyph.toneColor(part.tone) : "transparent"
                startAngle: part ? part.from : 0
                sweepAngle: part ? part.sweep : 0
            }
            ProgressArc {
                objectName: "cardRing"
                readonly property var part: glyph.goal ? glyph.goal.lit : null
                visible: part !== null
                width: glyph.width
                height: width
                strokeWidth: Theme.dp(2)
                color: part ? glyph.toneColor(part.tone) : "transparent"
                startAngle: part ? part.from : 0
                sweepAngle: part ? part.sweep : 0
            }
            Repeater {
                model: metric.loading ? 0 : glyph.count
                ProgressArc {
                    readonly property real span: 288 / glyph.count
                    readonly property var part: metric.discrete ? glyph.discreteParts[index] : null
                    objectName: "cardSegment" + index
                    width: glyph.width
                    height: width
                    strokeWidth: Theme.dp(2)
                    // unlit: a range arc's track is surfaceContainerHigh (D/twc.java:76), a discrete arc's the goal
                    // arcs' (D/twc.java:157)
                    color: metric.segments[index] ? metric.segmentColor
                                                  : metric.discrete ? metric.trackColor : Theme.color.surfaceContainerHigh
                    startAngle: part ? part.from : 126 + index * span + (index > 0 ? glyph.gap / 2 : 0)
                    sweepAngle: part ? part.sweep
                                     : span - (index > 0 ? glyph.gap / 2 : 0) - (index < glyph.count - 1 ? glyph.gap / 2 : 0)
                }
            }
            // the marker: the card's colour cut round a white dot, on the ring
            Rectangle {
                id: cut
                objectName: "cardMarkerCut"
                readonly property real angle: (126 + 288 * Math.min(1, Math.max(0, metric.marker))) * Math.PI / 180
                visible: !metric.loading && glyph.count > 0 && metric.marker >= 0
                width: dot.width + Theme.dp(2)
                height: width
                radius: width / 2
                color: metric.containerColor
                x: glyph.width / 2 + glyph.radius * Math.cos(angle) - width / 2
                y: glyph.width / 2 + glyph.radius * Math.sin(angle) - height / 2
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
            // R22-C: the badge in the arc's gap at the bottom: a goal arc's from the goal on ("%dx" from 2 to under 10,
            // else a check: D/vdn.java, D/spu.java I(): 16 dp, 10 dp under the box's bottom edge on stock's 44 dp), a
            // discrete arc's check once every segment is lit (D/mxq.java cX(): 7 dp under it); in the arc's colour
            Item {
                id: arcBadge
                objectName: "cardGoalBadge"
                readonly property string kind: metric.loading ? ""
                                             : glyph.goal ? (metric.scoreArc ? "" : glyph.goal.badge)
                                             : metric.discrete && Format.allLit(metric.segments) ? "check" : ""
                readonly property color tint: glyph.goal ? glyph.toneColor(glyph.goal.badgeTone) : metric.segmentColor
                // stock's 16 dp at its 44 dp box, on ours; the "%dx" text as large as it needs
                readonly property real size: Math.round(Theme.dp(16) * glyph.width / Theme.dp(44))
                visible: kind !== ""
                width: kind === "times" ? Math.max(size, timesText.implicitWidth) : size
                height: kind === "times" ? Math.max(size, timesText.implicitHeight) : size
                x: (glyph.width - width) / 2
                // its centre below the ring's centre: stock's 24 (goal) or 21 (discrete) dp on its 22 dp radius
                y: glyph.width / 2 + glyph.radius * (glyph.goal ? 24 : 21) / 22 - height / 2
                Icon {
                    objectName: "cardGoalCheck"
                    visible: arcBadge.kind === "check"
                    anchors.fill: parent
                    name: "ms-check"
                    color: arcBadge.tint
                }
                Label {
                    id: timesText
                    objectName: "cardGoalTimes"
                    visible: arcBadge.kind === "times"
                    anchors.centerIn: parent
                    //% "%1x"
                    //: %1 is how many times the day's goal was reached (2 to 9; stock 0x7f140083)
                    text: visible ? qsTrId("id-goal-times").arg(glyph.goal.times) : ""
                    role: "bodyExtraSmall"
                    color: arcBadge.tint
                    font.features: Theme.tabularNumerals
                }
            }
        }
        Label {
            width: parent.width - glyph.width - parent.spacing
            // level with the ring's centre (a badge under the ring makes the glyph taller)
            y: (glyph.width - height) / 2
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
