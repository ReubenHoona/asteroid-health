/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The empty states (health-fitness-23): stock's wording where there is nothing to show. Run twice by
 * run-all.sh: on the fixtures "empty" (a watch with no data at all) and "stale" (today's readings end
 * three hours ago); the test reads from the data which of the two it is on.
 */

import QtQuick
import QtTest
import Nemo.Configuration
import org.asteroid.controls

import "../src/data"
import "../src/data/HealthStats.js" as Stats

Item {
    width: 384
    height: 384

    Item {
        id: screen
        width: 384
        height: 384
        clip: true
        Item { id: host; anchors.fill: parent }
    }

    ConfigurationValue { id: use12h; key: "/org/asteroidos/settings/use-12h-format"; defaultValue: true }

    TestCase {
        name: "HealthStates"
        when: windowShown

        property var app: null

        function typeName(o) {
            return String(o).replace(/_QML(TYPE)?_[0-9]+.*$/, "").replace(/\(0x.*$/, "")
        }

        function byName(item, name) {
            if (!item)
                return null
            if (item.objectName === name)
                return item
            var kids = item.children || []
            for (var i = 0; i < kids.length; i++) {
                var r = byName(kids[i], name)
                if (r)
                    return r
            }
            return null
        }

        function startApp() {
            if (app)
                app.destroy()
            var c = Qt.createComponent(Qt.resolvedUrl("../src/main.qml"))
            compare(c.status, Component.Ready, c.errorString())
            app = c.createObject(host, { width: 384, height: 384 })
            verify(app)
            wait(400)
        }

        function stack() {
            return byName(app, "pageStack")
        }

        function open(key, pageName) {
            var page = byName(app, "todayList") ? byName(app, "todayList").parent : null
            verify(page)
            app.openStat(key)
            wait(700)
            compare(typeName(stack().currentLayer), pageName)
            return stack().currentLayer
        }

        function back() {
            stack().pop(stack().currentLayer)
            wait(600)
        }

        // empty: nothing was ever logged; stale: heart rate readings, the last one over 2 hours old (R25-F: still the
        // day's latest, which stock's card and page show however old)
        readonly property bool empty: HealthData.heartDay(HealthData.today).count === 0

        function test_0_list() {
            use12h.value = true
            wait(300)
            startApp()
            var page = byName(app, "todayList").parent
            var r = page.rows
            compare(r[0].value, empty ? "0" : r[0].value)
            var hr = r[8]
            compare(hr.key, "heartrate")
            if (empty) {
                // the heart rate card has no value
                compare(hr.value, "- -")
                // R19 PH-W3: without a reading stock's card has "- -" and nothing under it: no zone chip, no arc
                // (D/ydl.java:605-608, :666-667; the page keeps "No recent heart rate")
                compare(hr.subtitle, "")
                compare(hr.badge, "")
                compare(hr.segments.length, 0)
                compare(hr.marker, -1)
            } else {
                // R25-F (R19-C traces): the day's latest reading, three hours old, with its zone's chip (stock's card
                // shows the day's newest heart rate however old: D/hdr.java:65, D/urh.java:174-186)
                var day = HealthData.heartDay(HealthData.today)
                compare(hr.value, String(day.latest))
                verify(hr.subtitle !== "", "the zone's name")
                compare(hr.badge.indexOf("HEART_RATE_ZONE_"), 0)
            }
            if (empty) {
                compare(r[9].value, "- -")                                  // resting heart rate
                compare(r[10].value, "No data yet")                         // sleep (R5 E-22: stock's card)
                compare(r[10].subtitle, "Goal: 8 hr")
                compare(r[10].badge, "DEFAULT")                             // R19 PH-W2: stock's chip under it
                compare(r[1].badge, "DEFAULT")
                compare(r[10].progress, -1)
                compare(r[1].value, "0")
                compare(r[5].subtitle, "22 left")                          // R17 PH-W1: the day's AZM goal
                compare(r[5].progress, 0)
                compare(r[4].subtitle, "10 left")
                compare(r[6].key, "exercise")                               // M4 WO-10: no workout yet
                compare(r[6].value, "0 of 3")                              // R22-C: stock's value and line
                compare(r[6].subtitle, "Days this week")
                compare(r[6].segments.join(" "), "false false false")       // R22-C: the discrete arc, unlit
                compare(r[6].discrete, true)
                compare(r[7].subtitle, "0 of 9 hr")
                compare(r[11].key, "skintemp")                              // M4 WO-13: no night yet
                compare(r[11].value, "Wear your watch to sleep")
                compare(r[11].subtitle, "")
                compare(r[11].segments.join(" "), "false false false")      // R19 PH-W3: the range arc, unlit
                compare(r[11].discrete, true)                              // R22-C: stock's vhv (aafz.e)
                compare(r[11].marker, -1)
            } else {
                compare(r[11].value, "In range")                            // the stale fixture has the nights
            }
        }

        function test_1_heartRatePage() {
            var page = open("heartrate", "HeartrateDetailPage")
            var day = HealthData.heartDay(HealthData.today)
            compare(byName(page, "bpmValue").text, empty ? "- -" : String(day.latest))
            compare(byName(page, "hrRange").valueLabel.text, empty ? "- -" : byName(page, "hrRange").valueLabel.text)
            if (empty) {
                // R25-F: no reading of the day: stock's 'No recent heart rate' (the 2 hours line is the tile's)
                compare(byName(page, "bpmNote").text, "No recent heart rate")
                compare(byName(page, "hrRange").unit, "")
                compare(byName(page, "hrDayChart").points.length, 0)
                compare(byName(page, "zoneMinutes0").text, "0 min")
                compare(byName(page, "zoneNote").text, "Heart rate zones based on age and your " + HealthData.metrics.restingHr() + " bpm RHR.")
            } else {
                // R25-F: the day's latest reading, three hours old, with its time
                compare(byName(page, "bpmNote").text, HealthText.ageText(day.latestTime, page.today.getTime()))
                verify(byName(page, "hrDayChart").points.length > 10)
            }
            back()
        }

        function test_2_restingPage() {
            var page = open("resting", "RestingHeartRatePage")
            if (empty) {
                compare(byName(page, "restingToday").valueLabel.text, "- -")
                compare(byName(page, "restingAverage").valueLabel.text, "- -")
                compare(byName(page, "restingToday").unit, "")
            }
            back()
        }

        function test_3_stepsPage() {
            var page = open("steps", "StepsDetailPage")
            if (empty) {
                compare(byName(page, "stepsToday").valueLabel.text, "- -")
                compare(byName(page, "stepsToday").noteLabel.text, "No data yet")
                compare(byName(page, "stepsAverage").valueLabel.text, "- -")
                compare(byName(page, "stepsBestDay").valueLabel.text, "- -")
                compare(byName(page, "stepsBestHour").valueLabel.text, "- -")
                compare(byName(page, "stepsBestHour").noteLabel.text, "No best hour value")
                compare(byName(page, "stepsDayChart").visible, false)
            }
            back()
        }

        function test_4_sleepPage() {
            if (!empty)
                skip("the stale fixture has last night's sleep")
            var page = open("sleep", "SleepDetailPage")
            compare(byName(page, "sleepDuration").valueLabel.text, "- -")
            compare(byName(page, "sleepDuration").noteLabel.text, "No data yet")
            compare(byName(page, "sleepDuration").noteBottom, "Goal: 8 hr") // R5 E-22
            compare(byName(page, "sleepBedtime").visible, false)
            back()
        }

        function test_5_hourlyPage() {
            if (!empty)
                skip("empty fixture only")
            var page = open("hourly", "MetricDetailPage")
            compare(byName(page, "metricToday").valueLabel.text, "0")
            compare(byName(page, "metricToday").noteLabel.text, "0 of 9 hr")
            compare(byName(page, "metricAverage").valueLabel.text, "- -")
            back()
        }

        // the Skin temp variation page without a night: stock's empty state wraps inside the round screen (the cyan
        // headline was one line in its large type and cut at both sides)
        function test_7_skinTempPageWithoutANight() {
            if (!empty)
                skip("the stale fixture has the nights")
            var page = open("skintemp", "SkinTempPage")
            var label = byName(page, "skinTempState").valueLabel
            compare(label.text, "Wear your watch to sleep")
            verify(label.lineCount >= 2, "lines " + label.lineCount)
            verify(label.contentWidth <= label.width + 0.5)
            var p = label.mapToItem(app, (label.width - label.contentWidth) / 2, 0)
            var q = label.mapToItem(app, (label.width + label.contentWidth) / 2, label.contentHeight)
            function inside(x, y) { return (x - 192) * (x - 192) + (y - 192) * (y - 192) <= 188 * 188 }
            verify(inside(p.x, p.y) && inside(q.x, p.y) && inside(p.x, q.y) && inside(q.x, q.y),
                   "headline " + p.x + "," + p.y + " - " + q.x + "," + q.y)
            wait(300)
            var img = grabImage(page)
            img.save("/tmp/w3hlth-shots/states-skintemp-empty.png")
            back()
        }

        function test_6_ageAfterAnHour() {
            // a reading more than an hour old shows the time of day, in the 12 or 24 hour format
            var t = Math.floor(Date.now() / 1000) - 3 * 3600
            use12h.value = true
            wait(300)
            verify(/^\d{1,2}:\d\d\s?(am|pm)$/i.test(HealthText.ageText(t, Date.now())), HealthText.ageText(t, Date.now()))
            use12h.value = false
            wait(300)
            verify(/^\d{1,2}:\d\d$/.test(HealthText.ageText(t, Date.now())), HealthText.ageText(t, Date.now()))
            use12h.value = true
        }
    }
}
