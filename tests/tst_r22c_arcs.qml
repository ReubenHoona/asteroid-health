/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * R22-C: the Today cards' arcs as stock draws them (D = the Fitbit app's defpackage):
 * - R19-C rings: the goal arc (GoalArcUiModel D/vhw.java; D/twc.java:198-204 -> D/spu.java O() -> D/mxq.java cV(), cU()):
 *   298.8 degrees from 120.6 (mxq.cE(.., 0.17f)), the progress not capped, the track primaryDim at 24 % (seen on the
 *   card), a hole round the progress's end, laps past the goal in tertiaryDim, a check or "%dx" in the gap at the
 *   bottom; the icon in the arc's colour;
 * - R17-health L5: Cardio load without a target, stock's score arc of the load over the maximum (D/xjy.java:145,
 *   D/srg.java:1445 n());
 * - R19-C days: the Exercise days card's discrete segmented arc (D/ync.java:257, :85 s(); D/spu.java P() ->
 *   D/mxq.java cX()), and the skin temp card's states that are discrete arcs (D/acbf.java:596-623, D/aafz.java);
 *   stock's texts of the card ("Exercise", "%1$d of %2$d", "Days this week");
 * - PH-W5: the AZM card's goal is the daily one (AzmCardViewModel -> D/tfe.java:350, D/tew.java case 3).
 * Cards are made alone on a bench (invented values) and the Today list on make-fixtures.py's invented data.
 * Shots in /tmp/w3hlth-shots.
 */

import QtQuick
import QtTest
import org.asteroid.controls

import "../src/data"
import "../src/data/HealthFormat.js" as F
import "../src/theme"
import "../src/today"

Item {
    id: testRoot
    width: 400
    height: 400

    Rectangle { anchors.fill: parent; color: "black" }
    Item { id: bench; width: 384; height: 200 }
    Component { id: todayComp; TodayPage { width: 384; height: 384 } }
    property var made: []

    TestCase {
        name: "R22cArcs"
        when: windowShown

        function byName(item, name) {
            if (!item)
                return null
            if (item.objectName === name)
                return item
            var lists = [item.children, item.contentItem ? item.contentItem.children : null]
            for (var k = 0; k < lists.length; k++) {
                var d = lists[k]
                for (var i = 0; d && i < d.length; i++) {
                    var r = byName(d[i], name)
                    if (r)
                        return r
                }
            }
            return null
        }
        function colorIs(c, hex) {
            compare(String(c).toLowerCase(), hex.toLowerCase())
        }
        function card(props) {
            var c = Qt.createComponent(Qt.resolvedUrl("../src/ui/MetricCard.qml"))
            compare(c.status, Component.Ready, c.errorString())
            var p = { width: 300, title: "Steps", iconName: "eos-health-steps", category: "fitness", value: "6,240",
                      subtitle: "1,760 left" }
            for (var k in props)
                p[k] = props[k]
            var o = c.createObject(bench, p)
            verify(o)
            testRoot.made.push(o)
            wait(50)
            return o
        }
        function shot(item, name) {
            item.grabToImage(function (r) { r.saveToFile("/tmp/w3hlth-shots/" + name + ".png") })
            wait(80)
        }
        function cleanup() {
            for (var i = 0; i < testRoot.made.length; i++)
                testRoot.made[i].destroy()
            testRoot.made = []
            wait(0)
        }
        // a colour drawn with its alpha over another, as the screen shows it: [r, g, b] 0..255
        function over(top, bottom) {
            var a = top.a
            return [Math.round((top.r * a + bottom.r * (1 - a)) * 255), Math.round((top.g * a + bottom.g * (1 - a)) * 255),
                    Math.round((top.b * a + bottom.b * (1 - a)) * 255)]
        }
        function rgb(c) {
            return [Math.round(c.r * 255), Math.round(c.g * 255), Math.round(c.b * 255)]
        }
        function farthest(a, b) {
            return Math.max(Math.abs(a[0] - b[0]), Math.abs(a[1] - b[1]), Math.abs(a[2] - b[2]))
        }

        // the frame and the parts of a goal arc at each progress (stock cU's pqf/pqa/pqb)
        function test_a_goalArcParts() {
            fuzzyCompare(F.ARC_START, 0.17 * 360 / 2 + 90, 1e-9)
            fuzzyCompare(F.ARC_SWEEP, 360 - 0.17 * 360, 1e-9)
            var hole = F.goalArcHole()
            fuzzyCompare(hole, 3 / 22 * 180 / Math.PI, 1e-9)
            // nothing yet: the whole arc in the track colour
            var z = F.goalArc(0, hole)
            compare(z.lit, null)
            compare(z.rest.tone, "track")
            fuzzyCompare(z.rest.from, 120.6, 1e-9)
            fuzzyCompare(z.rest.sweep, 298.8, 1e-9)
            compare(z.badge, "")
            // below the goal: the progress in the arc's colour, the track after the hole round its end
            var h = F.goalArc(0.5, hole)
            compare(h.lit.tone, "content")
            fuzzyCompare(h.lit.from, 120.6, 1e-9)
            fuzzyCompare(h.lit.sweep, 149.4, 1e-9)
            compare(h.rest.tone, "track")
            fuzzyCompare(h.rest.from, 120.6 + 149.4 + hole, 1e-9)
            fuzzyCompare(h.rest.from + h.rest.sweep, 419.4, 1e-9)
            compare(h.badge, "")
            // too little left after the hole: no rest
            compare(F.goalArc(0.995, hole).rest, null)
            // the goal exactly: the whole arc in its colour and a check in the gap
            var m = F.goalArc(1, hole)
            compare(m.lit.tone, "content")
            fuzzyCompare(m.lit.sweep, 298.8, 1e-9)
            compare(m.rest, null)
            compare(m.badge, "check")
            compare(m.badgeTone, "content")
            // past it: the lap past the goal in the "over" colour over the whole arc in the arc's colour
            var o = F.goalArc(1.25, hole)
            compare(o.lit.tone, "over")
            fuzzyCompare(o.lit.sweep, 298.8 * 0.25, 1e-9)
            compare(o.rest.tone, "content")
            fuzzyCompare(o.rest.from + o.rest.sweep, 419.4, 1e-9)
            compare(o.badge, "check")
            compare(o.badgeTone, "over")
            // a whole number of laps: all of it in the "over" colour; "%dx" from 2 to under 10, a check from 10
            var two = F.goalArc(2, hole)
            compare(two.lit.tone, "over")
            fuzzyCompare(two.lit.sweep, 298.8, 1e-9)
            compare(two.badge, "times")
            compare(two.times, 2)
            compare(F.goalArc(2.5, hole).times, 2)
            compare(F.goalArc(9.99, hole).times, 9)
            compare(F.goalArc(10, hole).badge, "check")
            compare(F.goalArc(12.3, hole).badge, "check")
            // the progress: the value over the goal, not capped; a goal of 0 is none
            compare(F.goalProgress(15000, 10000), 1.5)
            compare(F.goalProgress(5000, 10000), 0.5)
            compare(F.goalProgress(5, 0), 0)
            compare(F.goalProgress(-3, 10), 0)
        }

        // stock's colours of the arcs (the Fitbit app's scheme: D/abjc.java:20, D/abjd.java)
        function test_b_colours() {
            colorIs(HealthPalette.goalArc, "#a8c7fa")               // primaryDim (abjd.q)
            colorIs(HealthPalette.goalArcOver, "#6dd58c")           // tertiaryDim (abjd.A)
            var t = HealthPalette.goalArcTrack
            fuzzyCompare(t.a, 0.24, 0.005)                          // bxb.h(primaryDim, 0.24f)
            compare(rgb(t).join(","), rgb(HealthPalette.goalArc).join(","))
            // no category tone any more where the card has no own arc colour (a discrete arc's DEFAULT)
            colorIs(HealthPalette.skinTemp(""), "#a8c7fa")
        }

        // a card's goal arc as drawn: the frame, the track seen on the card, the hole, the icon in the arc's colour
        function test_c_cardGoalArc() {
            var c = card({ progress: 0.62, iconColor: HealthPalette.goalArc, badge: "DEFAULT" })
            var ring = byName(c, "cardRing")
            var track = byName(c, "cardTrack")
            verify(ring && track)
            verify(ring.visible && track.visible)
            colorIs(ring.color, "#a8c7fa")
            fuzzyCompare(ring.startAngle, 120.6, 1e-6)
            fuzzyCompare(ring.sweepAngle, 298.8 * 0.62, 1e-6)
            fuzzyCompare(track.startAngle, 120.6 + 298.8 * 0.62 + F.goalArcHole(), 1e-6)
            fuzzyCompare(track.startAngle + track.sweepAngle, 419.4, 1e-6)
            // the track is seen on the card (R19-C: #2D3130 was not on #2F3036): primaryDim at 24 % over the card
            var seen = over(track.color, c.containerColor)
            verify(farthest(seen, rgb(c.containerColor)) >= 20, "track " + seen + " on " + rgb(c.containerColor))
            verify(farthest(rgb(HealthPalette.track), rgb(c.containerColor)) < 8)  // the old track, for the record
            // the ring on the icon's box: the same centre and radius as the range arcs
            var glyph = byName(c, "cardIcon")
            compare(ring.width, glyph.width)
            compare(ring.radius, glyph.radius)
            // the icon in the arc's colour; no badge below the goal
            var icon = null
            for (var i = 0; i < glyph.children.length; i++)
                if (glyph.children[i].name === "eos-health-steps")
                    icon = glyph.children[i]
            verify(icon)
            colorIs(icon.color, "#a8c7fa")
            verify(!byName(c, "cardGoalBadge").visible)
            compare(glyph.height, glyph.width)
            shot(c, "r22c-goal-arc")

            // nothing yet: the whole arc in the track colour, no progress
            var zero = card({ progress: 0 })
            verify(!byName(zero, "cardRing").visible)
            verify(byName(zero, "cardTrack").visible)
            fuzzyCompare(byName(zero, "cardTrack").sweepAngle, 298.8, 1e-6)

            // the goal met: the whole arc and a check in the gap, in the arc's colour, under the ring
            var met = card({ progress: 1 })
            verify(!byName(met, "cardTrack").visible)
            fuzzyCompare(byName(met, "cardRing").sweepAngle, 298.8, 1e-6)
            var badge = byName(met, "cardGoalBadge")
            verify(badge.visible)
            verify(byName(met, "cardGoalCheck").visible)
            compare(byName(met, "cardGoalCheck").name, "ms-check")
            colorIs(byName(met, "cardGoalCheck").color, "#a8c7fa")
            verify(!byName(met, "cardGoalTimes").visible)
            var g = byName(met, "cardIcon")
            verify(badge.y + badge.height / 2 > g.width / 2 + g.radius * 0.9, "the badge sits in the gap at the bottom")
            // the glyph is as tall as the badge reaches, so the value row starts below it
            verify(g.height >= badge.y + badge.height - 0.01)
            shot(met, "r22c-goal-met")

            // past the goal: the lap past it in tertiaryDim, the rest of the arc in the arc's colour, the check in tertiaryDim
            var past = card({ progress: 1.3 })
            colorIs(byName(past, "cardRing").color, "#6dd58c")
            fuzzyCompare(byName(past, "cardRing").sweepAngle, 298.8 * 0.3, 1e-6)
            colorIs(byName(past, "cardTrack").color, "#a8c7fa")
            colorIs(byName(past, "cardGoalCheck").color, "#6dd58c")
            // twice and more: "%dx"
            var twice = card({ progress: 3.4 })
            verify(byName(twice, "cardGoalTimes").visible)
            compare(byName(twice, "cardGoalTimes").text, "3x")
            colorIs(byName(twice, "cardGoalTimes").color, "#6dd58c")
            verify(!byName(twice, "cardGoalCheck").visible)
            // the text fits in the badge, and the value row starts below it
            var tb = byName(twice, "cardGoalBadge"), tt = byName(twice, "cardGoalTimes")
            verify(tb.width >= tt.implicitWidth - 0.01 && tb.height >= tt.implicitHeight - 0.01)
            verify(byName(twice, "cardIcon").height >= tb.y + tb.height - 0.01)
            shot(twice, "r22c-goal-3x")

            // a score arc: capped at 1, never a badge (D/via.java, D/vdu.java D())
            var score = card({ progress: 1.7, scoreArc: true })
            fuzzyCompare(byName(score, "cardRing").sweepAngle, 298.8, 1e-6)
            colorIs(byName(score, "cardRing").color, "#a8c7fa")
            verify(!byName(score, "cardGoalBadge").visible)
        }

        // R19-C days: the discrete segmented arc (D/mxq.java cX()): the goal arc's frame, the segments 0.08433735 of the
        // sweep apart less their round caps, unlit in the track colour, a check once all are lit
        function test_d_discreteArc() {
            fuzzyCompare(F.SEGMENT_SPACE, 0.08433735, 1e-9)
            var gap = F.discreteGap()
            fuzzyCompare(gap, 0.08433735 * 298.8 - 2 * 4 / 22 * 180 / Math.PI, 1e-9)
            verify(gap > 3 && gap < 6, "gap " + gap)
            var s = F.discreteSegments(3, gap)
            compare(s.length, 3)
            fuzzyCompare(s[0].from, 120.6, 1e-9)
            fuzzyCompare(s[2].from + s[2].sweep, 419.4, 1e-9)
            fuzzyCompare(s[1].from - (s[0].from + s[0].sweep), gap, 1e-9)
            fuzzyCompare(s[0].sweep, s[1].sweep, 1e-9)
            compare(F.discreteSegments(0, gap).length, 0)
            // the week's days (D/ync.java:85 s()): the days with a workout lit, then the days still to the goal
            compare(F.exerciseDaysSegments(2, 3).join(" "), "true true false")
            compare(F.exerciseDaysSegments(0, 3).join(" "), "false false false")
            compare(F.exerciseDaysSegments(3, 3).join(" "), "true true true")
            compare(F.exerciseDaysSegments(5, 3).join(" "), "true true true true true")
            compare(F.allLit([true, true]), true)
            compare(F.allLit([true, false]), false)
            compare(F.allLit([]), false)

            var c = card({ title: "Exercise", iconName: "eos-exercise", value: "2 of 3", subtitle: "Days this week",
                           segments: [true, true, false], segmentColor: HealthPalette.goalArc,
                           iconColor: HealthPalette.goalArc, discrete: true })
            for (var i = 0; i < 3; i++) {
                var seg = byName(c, "cardSegment" + i)
                verify(seg && seg.visible, "segment " + i)
                fuzzyCompare(seg.startAngle, s[i].from, 1e-6)
                fuzzyCompare(seg.sweepAngle, s[i].sweep, 1e-6)
            }
            colorIs(byName(c, "cardSegment0").color, "#a8c7fa")
            colorIs(byName(c, "cardSegment2").color, String(HealthPalette.goalArcTrack))
            verify(!byName(c, "cardRing").visible)
            verify(!byName(c, "cardMarker").visible)
            verify(!byName(c, "cardGoalBadge").visible)
            shot(c, "r22c-exercise-days")
            // every day: HIGHLIGHT and the check, in that colour
            var all = card({ title: "Exercise", iconName: "eos-exercise", value: "3 of 3", subtitle: "Days this week",
                             segments: [true, true, true], segmentColor: HealthPalette.goalArcOver,
                             iconColor: HealthPalette.goalArcOver, discrete: true })
            verify(byName(all, "cardGoalBadge").visible)
            colorIs(byName(all, "cardGoalCheck").color, "#6dd58c")
            colorIs(byName(all, "cardSegment1").color, "#6dd58c")
            shot(all, "r22c-exercise-days-all")
            // a range arc keeps its own frame and track (R19 PH-W3)
            var range = card({ title: "Skin temp variation", category: "health", value: "In range", textValue: true,
                               segments: [false, true, false], segmentColor: "#54D071", marker: 0.5 })
            compare(byName(range, "cardSegment0").startAngle, 126)
            colorIs(byName(range, "cardSegment0").color, String(Theme.color.surfaceContainerHigh))
            verify(!byName(range, "cardGoalBadge").visible)
        }

        // R17-health L5: Cardio load without a target is stock's score arc of the load over the maximum (60 while the
        // account's maximum is not known: srg.n())
        function test_e_cardioScore() {
            compare(F.CARDIO_MAX_DEFAULT, 60)
            compare(F.cardioScoreProgress(30, 0), 0.5)
            compare(F.cardioScoreProgress(90, 0), 1)
            compare(F.cardioScoreProgress(30, 120), 0.25)
            compare(F.cardioScoreProgress(-5, 0), 0)
            compare(F.cardioScoreProgress(0, 0), 0)
        }

        // the Today list on the fixtures: the cards' arcs as above
        function test_f_todayRows() {
            var page = todayComp.createObject(testRoot)
            testRoot.made.push(page)
            wait(300)
            var rows = page.rows
            function row(key) {
                for (var i = 0; i < rows.length; i++)
                    if (rows[i].key === key && rows[i].type === "card")
                        return rows[i]
                return null
            }
            var t = HealthData.today
            var s = HealthData.summary(t)
            // the activity cards: the goal arc, not capped, the icon in the arc's colour
            var steps = HealthData.stepsOf(t)
            var r = row("steps")
            fuzzyCompare(r.progress, steps / HealthData.goalOf("steps"), 1e-9)
            colorIs(r.iconColor, "#a8c7fa")
            compare(r.scoreArc, false)
            compare(r.discrete, false)
            // PH-W5: the AZM card against the day's AZM goal (22 by default), not the week's 150
            var azm = row("azm")
            compare(HealthData.goalOf("azm"), 22)
            fuzzyCompare(azm.progress, (s.azm || 0) / 22, 1e-9)
            compare(azm.subtitle, HealthText.goalText(s.azm || 0, 22, "azm"))
            colorIs(row("energy").iconColor, "#a8c7fa")
            colorIs(row("distance").iconColor, "#a8c7fa")
            colorIs(row("floors").iconColor, "#a8c7fa")
            // the sleep card's arc: the time asleep over the goal, not capped
            var night = HealthData.sleep()
            verify(night.valid)
            fuzzyCompare(row("sleep").progress, night.main.asleepMin / HealthData.sleepGoalOf(night), 1e-9)
            colorIs(row("sleep").iconColor, "#a8c7fa")
            // Exercise days: stock's texts and the discrete arc of the week
            var week = F.exerciseWeek(HealthData.weekWorkouts(t), F.weekStartMs(t.getTime()))
            var ex = row("exercise")
            compare(ex.title, "Exercise")
            compare(ex.value, week.done + " of 3")
            compare(ex.subtitle, "Days this week")
            compare(ex.discrete, true)
            compare(ex.segments.join(" "), F.exerciseDaysSegments(week.done, 3).join(" "))
            colorIs(ex.segmentColor, week.done >= 3 ? "#6dd58c" : "#a8c7fa")
            colorIs(ex.iconColor, week.done >= 3 ? "#6dd58c" : "#a8c7fa")
            compare(ex.badge, "")
            compare(ex.progress, -1)
            // Cardio load: a score arc either way, capped, no over-goal badge
            var cardio = HealthData.cardioLoad(t)
            var cr = row("cardioload")
            compare(cr.scoreArc, true)
            if (cardio.hasTarget && cardio.high > 0)
                fuzzyCompare(cr.progress, Math.min(1, (cardio.load || 0) / cardio.high), 1e-9)
            else
                fuzzyCompare(cr.progress, F.cardioScoreProgress(cardio.load || 0, 0), 1e-9)
            colorIs(cr.iconColor, "#a8c7fa")
            // skin temp: the fixture's morning is in range (a range arc), its icon in the range's green
            var sk = row("skintemp")
            compare(sk.discrete, false)
            colorIs(sk.iconColor, "#54D071")
            // the other states (D/acbf.java:596-623): discrete arcs; tracking and analyzing an empty score arc
            compare(F.skinTempArc({ state: "aboveRange" }).discrete, true)
            compare(F.skinTempArc({ state: "belowRange" }).discrete, true)
            compare(F.skinTempArc({ state: "noData" }).discrete, true)
            compare(F.skinTempArc({ state: "calibrating", nightsLeft: 2 }).discrete, true)
            compare(F.skinTempArc({ state: "inRange", devC: 0.9, loC: -0.6, hiC: 0.6 }).discrete, true)
            compare(F.skinTempArc({ state: "inRange", devC: 0.1, loC: -0.6, hiC: 0.6 }).discrete, false)
            compare(F.skinTempArc({ state: "tracking" }).discrete, false)
            // the cards with no arc keep their category's icon colour
            colorIs(row("hourly").iconColor, "#43DCD0")
            colorIs(row("resting").iconColor, "#2BC7F7")
        }

        // the rendered Exercise days card on the list
        function test_g_exerciseCardDrawn() {
            var page = todayComp.createObject(testRoot)
            testRoot.made.push(page)
            wait(300)
            var keys = page.rows.map(function (r) { return r.key })
            page.list.positionViewAtIndex(keys.indexOf("exercise"), ListView.Center)
            wait(300)
            var c = byName(page, "card-exercise")
            verify(c)
            compare(c.discrete, true)
            verify(byName(c, "cardSegment0").visible)
            verify(byName(c, "cardSegment" + (c.segments.length - 1)).visible)
            fuzzyCompare(byName(c, "cardSegment0").startAngle, 120.6, 1e-6)
            shot(testRoot, "r22c-today-exercise")
        }
    }
}
