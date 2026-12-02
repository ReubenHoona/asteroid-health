/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * R20-B: Health's distances in miles or kilometres by qml-asteroid's UnitSystem, the one rule of every app: the
 * phone's unit system (settings/imperial-units, asteroid-btsyncd), else the time zone's country, else the language's
 * region; imperial for US, LR and MM only, as stock (Fitbit tzc.java b(): Great Britain gets kilometres).
 * test_01 reads the harness's own en_GB language and its fictional time zone (no country): kilometres. The others
 * replace UnitSystem's zone and language with neutral examples and put them back; the phone's key is written as
 * asteroid-btsyncd writes it and reset after. The data is make-fixtures.py's invented one.
 */

import QtQuick
import QtTest
import Nemo.Configuration
import org.asteroid.controls
import org.asteroid.utils

import "../src/data"
import "../src/today"

Item {
    id: testRoot
    width: 384
    height: 384

    ConfigurationValue { id: units; key: "/org/asteroidos/settings/imperial-units" }
    Component { id: todayComp; TodayPage { width: 384; height: 384 } }
    property var made: null

    TestCase {
        name: "R20bHealthUnits"
        when: windowShown

        function cleanup() {
            if (testRoot.made)
                testRoot.made.destroy()
            testRoot.made = null
            units.value = undefined
            UnitSystem._zone = Qt.binding(function () { return ZoneInfo.zone })
            UnitSystem.localeName = ""
            wait(200)
        }
        function use(zone, lang) {
            UnitSystem._zone = zone
            UnitSystem.localeName = lang
        }
        function check(expected, why) {
            compare(HealthText.imperial, expected, why)
            compare(HealthText.distanceText(8047).indexOf(expected ? "mi" : "km") > 0, true,
                    why + ": " + HealthText.distanceText(8047))
        }
        function distanceRow() {
            testRoot.made = todayComp.createObject(testRoot)
            verify(testRoot.made)
            wait(300)
            var rows = testRoot.made.rows
            for (var i = 0; i < rows.length; i++)
                if (rows[i].key === "distance")
                    return rows[i]
            return null
        }

        // the finding: an en_GB language showed miles while the phone had not sent its unit
        function test_01_en_GB_language_without_a_zone_country() {
            compare(Qt.locale().name, "en_GB", "the harness's language")
            compare(ZoneInfo.country(ZoneInfo.zone), "", "the harness's fictional zone has no country")
            check(false, "en_GB, phone unset: kilometres")
            var r = distanceRow()
            verify(r)
            compare(r.unit, "km")
        }
        function test_02_en_GB_language_metric_zone() {
            use("Europe/Berlin", "en_GB")
            check(false, "en_GB in a metric zone")
        }
        function test_03_en_US_language_US_zone() {
            use("America/New_York", "en_US")
            check(true, "en_US in a US zone")
            var r = distanceRow()
            verify(r)
            compare(r.unit, "mi")
        }
        function test_04_unknown_zone() {
            use("Mars/Olympus_Mons", "en_GB")
            check(false, "unknown zone, en_GB")
            use("Mars/Olympus_Mons", "en_US")
            check(true, "unknown zone, en_US")
        }
        function test_05_the_phone_wins() {
            use("Europe/Berlin", "en_GB")
            units.value = true
            tryCompare(HealthText, "imperial", true)
            use("America/New_York", "en_US")
            units.value = false
            tryCompare(HealthText, "imperial", false)
        }
    }
}
