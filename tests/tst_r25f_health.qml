/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * R25-F (R19-C traces; D = the Fitbit app's defpackage):
 * - the heart rate the Today card and the Heart rate page show: the day's latest reading, however old. Stock's card
 *   and page read one number (D/yqt.java:34 acma.g(uxq.a)): the newest passive heart rate stat between the day's start
 *   and the next day's (D/urh.java:174-186, D/uxc.java:201-219, D/hdr.java:65), the live readings replacing it
 *   (D/egl.java:174, D/url.java:2130); "- -" only for none (D/ydl.java:600-604). The 2 hours are the heart rate
 *   tile's chart (D/aapt.java:27);
 * - stock's Loading state of an arc (vdf "Loading"; the skin temp card while tracking or analyzing, D/acbf.java:593-594
 *   aafz.d), drawn by D/vdu.java d() (:1103-1215) and D/cry.java case 4: no ring, the icon in the arc's colour and an
 *   endless comet round it, three animations of one 1500 ms period (the turn 270 -> 630 linear; the head 0.01 -> 0.99,
 *   CubicBezier(0.35, 0, 0.25, 1); the tail 0 -> 1, CubicBezier(0.8, 0, 0.7, 0.5) over 1400 ms after 100), in a sweep
 *   gradient from nothing at 0.3 of the turn to the full colour at its end, the turn starting 11 degrees past the head.
 * - p-l10n WO-5: the Morning brief's "%n of %1 days this week" as stock's plural 0x7f12005c (D/twc.java:3078), so the
 *   catalogues hold stock's translations.
 * Cards are made alone on a bench with invented values. Shots in /tmp/w3hlth-shots.
 */

import QtQuick
import QtTest
import org.asteroid.controls

import "../src/data"
import "../src/data/HealthFormat.js" as F
import "../src/theme"

Item {
    id: testRoot
    width: 400
    height: 400

    Rectangle { anchors.fill: parent; color: "black" }
    Item { id: bench; width: 384; height: 200 }
    property var made: []

    TestCase {
        name: "R25fHealth"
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
            var p = { width: 300, title: "Skin temp variation", iconName: "eos-health-skintemp", category: "health",
                      value: "Tracking…", textValue: true, subtitle: "" }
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

        // ---- the heart rate's staleness ----

        // the day's latest reading is shown whatever its age; none: 0 ("- -")
        function test_a_theDaysLatestReadingHoweverOld() {
            var now = Math.floor(Date.now() / 1000)
            compare(F.heartRateShown({ count: 40, latest: 72, latestTime: now - 3 * 3600 }), 72)
            compare(F.heartRateShown({ count: 40, latest: 72, latestTime: now - 10 * 3600 }), 72)
            compare(F.heartRateShown({ count: 1, latest: 64, latestTime: now - 60 }), 64)
            compare(F.heartRateShown({ count: 0, latest: 0, latestTime: 0 }), 0)
            compare(F.heartRateShown(undefined), 0)
            compare(F.heartRateShown(null), 0)
        }

        // ---- the Loading state ----

        // the three animations at points of the period (stock's easings; reference values of the curves)
        function test_b_theLoadingAnimations() {
            compare(F.LOADING_PERIOD_MS, 1500)
            fuzzyCompare(F.cubicBezier(0.35, 0, 0.25, 1, 0.5), 0.760227, 1e-5)
            fuzzyCompare(F.cubicBezier(0.8, 0, 0.7, 0.5, 0.5), 0.113549, 1e-5)
            compare(F.cubicBezier(0.35, 0, 0.25, 1, 0), 0)
            compare(F.cubicBezier(0.35, 0, 0.25, 1, 1), 1)
            var cases = [
                // phase, turn, head, tail, sweep (degrees)
                [0, 270, 0.01, 0, 3.6],
                [0.05, 288, 0.017322, 0, 6.2359],
                [0.25, 360, 0.268233, 0.011965, 92.2564],
                [0.5, 450, 0.755023, 0.092589, 238.4763],
                [0.75, 540, 0.945524, 0.396046, 197.8121],
                [0.9, 594, 0.983742, 0.788852, 70.1602]
            ]
            for (var i = 0; i < cases.length; i++) {
                var c = cases[i]
                var a = F.loadingArc(c[0])
                fuzzyCompare(a.turn, c[1], 1e-6)
                fuzzyCompare(a.head, c[2], 1e-5)
                fuzzyCompare(a.tail, c[3], 1e-5)
                fuzzyCompare(a.sweep, c[4], 1e-3)
                // the comet runs from the tail to the head
                fuzzyCompare(a.from, a.turn + 360 * Math.min(a.head, a.tail), 1e-6)
                fuzzyCompare(a.headAngle, a.turn + 360 * a.head, 1e-6)
            }
            // one period: the phase wraps
            fuzzyCompare(F.loadingArc(1.25).head, F.loadingArc(0.25).head, 1e-9)
        }

        // the sweep gradient: the head nearly solid (349 of 360 degrees, 0.956), nothing from 241 degrees behind it
        function test_c_theCometFades() {
            var a = F.loadingArc(0.5)
            fuzzyCompare(F.loadingAlpha(a, a.headAngle), (349 / 360 - 0.3) / 0.7, 1e-9)
            fuzzyCompare(F.loadingAlpha(a, a.headAngle - 120), (229 / 360 - 0.3) / 0.7, 1e-9)
            compare(F.loadingAlpha(a, a.headAngle - 241.5), 0)
            var parts = F.loadingPieces(a, 12)
            compare(parts.length, 12)
            fuzzyCompare(parts[0].from, a.from, 1e-9)
            fuzzyCompare(parts[11].from + parts[11].sweep, a.from + a.sweep, 1e-9)
            for (var i = 1; i < parts.length; i++)
                verify(parts[i].alpha >= parts[i - 1].alpha, "brighter towards the head, piece " + i)
            verify(parts[11].alpha > 0.9)
            verify(parts[0].alpha < 0.1, "the tail nearly gone: " + parts[0].alpha)
        }

        // the skin temp card while tracking or analyzing: the Loading state (aafz.d), not a plain ring
        function test_d_skinTempTrackingIsLoading() {
            var t = F.skinTempArc({ state: "tracking" })
            compare(t.loading, true)
            compare(t.progress, -1)
            compare(t.segments.length, 0)
            compare(F.skinTempArc({ state: "analyzing" }).loading, true)
            compare(F.skinTempArc({ state: "inRange", devC: 0.1, loC: -0.6, hiC: 0.6 }).loading === true, false)
            compare(F.skinTempArc({ state: "noData" }).loading === true, false)
        }

        // the card in the Loading state: the comet and the icon in the arc's colour, no ring, track, segment or badge;
        // the comet turns while the card is shown
        function test_e_theLoadingCard() {
            var c = card({ loading: true, iconColor: "#54D071" })
            var spin = byName(c, "cardLoading")
            verify(spin)
            compare(spin.visible, true)
            compare(byName(c, "cardRing").visible, false)
            compare(byName(c, "cardTrack").visible, false)
            compare(byName(c, "cardGoalBadge").visible, false)
            compare(byName(c, "cardSegment0"), null)
            var icon = byName(c, "cardIcon").children[0]
            colorIs(icon.color, String(HealthPalette.goalArc))
            // the ring of our arcs (the glyph is the ring's size)
            compare(byName(c, "cardIcon").width, Theme.size.iconSmall + Theme.dp(8))
            compare(spin.width, byName(c, "cardIcon").width)
            // it turns
            verify(spin.spinning)
            var p0 = spin.phase
            wait(300)
            verify(spin.phase !== p0, "the phase moves: " + p0 + " " + spin.phase)
            // the pieces carry the gradient: the one at the head the arc's colour nearly solid
            var head = byName(c, "cardLoadingPiece" + (spin.pieces - 1))
            verify(head)
            shot(c, "r25f-loading-card")
        }

        // a card not loading keeps its arcs (the goal ring here) and has no comet
        function test_f_notLoading() {
            var c = card({ title: "Steps", iconName: "eos-health-steps", category: "fitness", value: "6,240",
                           textValue: false, subtitle: "1,760 left", progress: 0.78 })
            compare(byName(c, "cardLoading").visible, false)
            compare(byName(c, "cardRing").visible, true)
        }

        // ---- p-l10n WO-5: the Morning brief's exercise days as stock's plural ----

        // stock's 0x7f12005c "%1$d of %2$d days this week" (D/twc.java:3078, the form by the days done) is a plural,
        // so the line is a numerus message: the English the same for every count, the catalogues stock's forms
        function test_g_theExerciseDaysArePlural() {
            compare(qsTrId("id-exercise-days-week", 2).arg(3), "2 of 3 days this week")
            compare(qsTrId("id-exercise-days-week", 1).arg(3), "1 of 3 days this week")
            function forms(lang) {
                var x = new XMLHttpRequest()
                x.open("GET", Qt.resolvedUrl("../i18n/asteroid-health." + lang + ".ts"), false)
                x.send()
                var m = x.responseText.match(/<message[^>]*id="id-exercise-days-week"[^>]*>[\s\S]*?<\/message>/)
                verify(m, "the message in " + lang)
                verify(/numerus="yes"/.test(m[0]), "numerus in " + lang)
                return (m[0].match(/<numerusform>[^<]*<\/numerusform>/g) || []).map(function (f) {
                    return f.replace(/<\/?numerusform>/g, "")
                })
            }
            // German (stock's no-break spaces) and Russian (three forms)
            compare(forms("de"), ["%n von %1 Tag in dieser Woche", "%n von %1 Tagen in dieser Woche"])
            compare(forms("ru"), ["%n день из %1 на этой неделе", "%n дня из %1 на этой неделе",
                                  "%n дней из %1 на этой неделе"])
            compare(forms("en"), ["%n of %1 days this week", "%n of %1 days this week"])
        }
    }
}
