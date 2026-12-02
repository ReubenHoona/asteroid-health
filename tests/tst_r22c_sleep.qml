/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * R22-C, R19-C goalchip: the Sleep page's goal chip as stock's (SleepDetailsViewModel's "Sleep duration" card,
 * D/zni.java:672-692 in the Fitbit app): the night's time asleep against the sleep goal, "Goal met" on GOAL_MET's
 * colours once it reaches it, else "Goal not met" on SLEEP_GOAL_NOT_MET's, "No goal set" without a goal; without a
 * night no chip and the goal as before ("Goal: 8 hr", R5 E-22). R19-C colours: the stage rows' colours as stock's.
 * Invented nights on make-fixtures.py's data.
 * Shots in /tmp/w3hlth-shots.
 */

import QtQuick
import QtTest
import org.asteroid.controls

import "../src/data"
import "../src/data/HealthFormat.js" as F
import "../src/sleep"
import "../src/theme"

Item {
    id: testRoot
    width: 384
    height: 384

    Rectangle { anchors.fill: parent; color: "black" }
    Component { id: pageComp; SleepDetailPage { width: 384; height: 384 } }
    property var made: null

    TestCase {
        name: "R22cSleepGoalChip"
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
        function cleanup() {
            if (testRoot.made)
                testRoot.made.destroy()
            testRoot.made = null
            wait(0)
        }
        function night(asleep, goal) {
            return { valid: true, goalMin: goal, scoreLabel: "Good",
                     main: { asleepMin: asleep, startMs: new Date(2026, 10, 24, 23, 0).getTime(),
                             endMs: new Date(2026, 10, 25, 7, 0).getTime(), levels: "stages",
                             awakeMin: 30, remMin: 90, lightMin: 240, deepMin: 90 } }
        }
        function page(n) {
            testRoot.made = pageComp.createObject(testRoot)
            verify(testRoot.made)
            if (n !== undefined)
                testRoot.made.night = n
            wait(200)
            return testRoot.made
        }

        function test_a_badge() {
            compare(F.sleepGoalBadge(500, 480), "GOAL_MET")
            compare(F.sleepGoalBadge(480, 480), "GOAL_MET")
            compare(F.sleepGoalBadge(479, 480), "SLEEP_GOAL_NOT_MET")
            compare(F.sleepGoalBadge(0, 480), "SLEEP_GOAL_NOT_MET")
            compare(F.sleepGoalBadge(300, 0), "SLEEP_GOAL_NOT_SET")
            compare(HealthText.sleepGoalChipText("GOAL_MET"), "Goal met")
            compare(HealthText.sleepGoalChipText("SLEEP_GOAL_NOT_MET"), "Goal not met")
            compare(HealthText.sleepGoalChipText("SLEEP_GOAL_NOT_SET"), "No goal set")
        }

        // a night that reached its goal: "Goal met" in GOAL_MET's colours, no "Goal: ..." line
        function test_b_met() {
            var p = page(night(500, 480))
            var d = byName(p, "sleepDuration")
            compare(d.valueLabel.text, "8 hr 20 min")
            compare(d.badge, "GOAL_MET")
            verify(d.badgeChip.visible)
            compare(d.badgeLabel.text, "Goal met")
            colorIs(d.badgeChip.color, "#6dd58c")
            colorIs(d.badgeLabel.color, "#072711")
            compare(d.badgeChip.radius, Theme.dp(10))
            compare(d.noteBottom, "")
            compare(d.noteLabel.text, "Good")
            // centred under the value
            var c = d.badgeChip.mapToItem(d, d.badgeChip.width / 2, 0)
            verify(Math.abs(c.x - d.width / 2) < 1, "centred " + c.x)
            d.grabToImage(function (r) { r.saveToFile("/tmp/w3hlth-shots/r22c-sleep-goal-met.png") })
            wait(80)
        }

        // short of it: "Goal not met" in SLEEP_GOAL_NOT_MET's colours (the night's own goal, as stored)
        function test_c_notMet() {
            var p = page(night(420, 480))
            var d = byName(p, "sleepDuration")
            compare(d.badge, "SLEEP_GOAL_NOT_MET")
            compare(d.badgeLabel.text, "Goal not met")
            colorIs(d.badgeChip.color, "#ffba2b")
            colorIs(d.badgeLabel.color, "#271900")
            // the night's own goal counts, not the one in force
            p.night = night(420, 400)
            wait(100)
            compare(d.badge, "GOAL_MET")
            d.grabToImage(function (r) { r.saveToFile("/tmp/w3hlth-shots/r22c-sleep-goal-not-met.png") })
            wait(80)
        }

        // R19-C colours: the stages' dots and lines in stock's colours (IconColor SLEEP_STAGE_AWAKE, _REM, _LIGHT, _DEEP:
        // D/aahx.java:175-184 -> ProtectedColors, D/vri.java, D/usn.java:287), not the WELLNESS tones
        function test_e_stageColours() {
            var p = page(night(450, 480))
            var want = ["#ff9bbb", "#ebf1ff", "#90baff", "#8d62c5"]
            for (var i = 0; i < 4; i++) {
                colorIs(byName(p, "stageDot" + i).color, want[i])
                colorIs(byName(p, "stageValue" + i).color, want[i])
            }
            colorIs(HealthPalette.sleepRem, "#ebf1ff")
            colorIs(HealthPalette.sleepLight, "#90baff")
            colorIs(HealthPalette.sleepDeep, "#8d62c5")
        }

        // no night: no chip, the goal it would be held against
        function test_d_noNight() {
            var p = page({ valid: false })
            var d = byName(p, "sleepDuration")
            verify(!d.badgeChip.visible)
            compare(d.badge, "")
            compare(d.noteBottom, HealthText.sleepGoalText(HealthData.sleepGoalMin))
            verify(d.noteBottom.indexOf("Goal: ") === 0)
        }
    }
}
