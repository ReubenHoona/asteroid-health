/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * R22-C, p-l10n WO-10 (health half): the Health screens' dates in each locale's own order and words, from ICU skeletons
 * as stock writes them (D = the Fitbit app's defpackage): a day "MMMEd" (D/aibv.java D()), the sync row's "MMMMd" and,
 * over a year, the medium date (D/aibv.java:8970-8986 w(), :110 C()), a week as ICU's interval (DateUtils), the Steps
 * page's best day with its full weekday. Before, fixed Qt patterns ("ddd d MMM", "d MMM - d MMM", "d MMMM"/"MMMM d")
 * wrote the English order in every language. The locale is TimeFormat's (the system's unless a test sets it).
 */

import QtQuick
import QtTest
import org.asteroid.controls
import org.asteroid.utils

import "../src/data"
import "../src/today"

Item {
    id: testRoot
    width: 384
    height: 384

    Component { id: rowComp; SyncRow { width: 300 } }
    property var made: null

    TestCase {
        name: "R22cDates"
        when: windowShown

        // Wednesday 25 November 2026, noon
        readonly property var today: new Date(2026, 10, 25, 12)

        function use(name) {
            TimeFormat.locale = Qt.locale(name)
            compare(TimeFormat.locale.name, name)
        }
        function cleanup() {
            TimeFormat.locale = Qt.locale()
            if (testRoot.made)
                testRoot.made.destroy()
            testRoot.made = null
            wait(0)
        }

        // a day before this week: stock's skeleton MMMEd in each locale
        function test_a_dayText() {
            var d = new Date(2026, 10, 3, 12)   // Tuesday 3 November 2026
            var want = { en_US: "Tue, Nov 3", en_GB: "Tue 3 Nov", de_DE: "Di., 3. Nov.", ja_JP: "11月3日(火)" }
            for (var loc in want) {
                use(loc)
                compare(HealthText.dayText(d, today), want[loc], loc)
                compare(HealthText.dayText(d, today), DateFormat.format(d, "MMMEd", loc), loc)
            }
            use("ko_KR")
            compare(HealthText.dayText(d, today), DateFormat.format(d, "MMMEd", "ko_KR"))
            // this week: the weekday in the language; today and yesterday as words
            use("de_DE")
            compare(HealthText.dayText(new Date(2026, 10, 23, 12), today), "Montag")
            compare(HealthText.dayText(today, today), "Today")
        }

        // a week that did not end today: ICU's interval of its first and last day, never "d MMM - d MMM"
        function test_b_weekText() {
            var end = new Date(2026, 10, 9, 12)
            var first = new Date(2026, 10, 3, 12)
            var locs = ["en_US", "en_GB", "de_DE", "ja_JP", "hu_HU"]
            for (var i = 0; i < locs.length; i++) {
                use(locs[i])
                var w = HealthText.weekText(end, today)
                compare(w, DateFormat.formatRange(first, end, "MMMd", locs[i]), locs[i])
                verify(w.indexOf(" - ") < 0, locs[i] + ": " + w)
            }
            use("en_GB")
            compare(HealthText.weekText(end, today).replace(/[   ]/g, ""), "3–9Nov")
            use("ja_JP")
            verify(/^11月3日.*9日$/.test(HealthText.weekText(end, today)), HealthText.weekText(end, today))
            // over two months
            use("en_US")
            var w2 = HealthText.weekText(new Date(2026, 10, 2, 12), today)
            verify(w2.indexOf("Oct") >= 0 && w2.indexOf("Nov") >= 0, w2)
            compare(HealthText.weekText(today, today), "Last 7 days")
        }

        // the sync row's date: MMMMd within a year, the medium date before (stock aibv.w)
        function test_c_syncWhen() {
            testRoot.made = rowComp.createObject(testRoot)
            var row = testRoot.made
            var now = new Date(2026, 10, 25, 15, 0)
            var y = new Date(2026, 10, 24, 22, 0).getTime()
            var want = { en_US: "November 24", en_GB: "24 November", ja_JP: "11月24日", hu_HU: "november 24." }
            for (var loc in want) {
                use(loc)
                compare(row.whenText(y, now), want[loc], loc)
            }
            var old = new Date(2025, 5, 2, 9, 0).getTime()
            use("en_US")
            compare(row.whenText(old, now), "Jun 2, 2025")
            use("en_GB")
            compare(row.whenText(old, now), "2 Jun 2025")
            use("de_DE")
            compare(row.whenText(old, now), DateFormat.format(new Date(old), "yMMMd", "de_DE"))
            // today: the time, never a date
            compare(row.whenText(new Date(2026, 10, 25, 7, 30).getTime(), now), TimeFormat.time(new Date(2026, 10, 25, 7, 30)))
        }

        // the Steps page's best day: its weekday, day and month in the locale's order
        function test_d_longDay() {
            var d = new Date(2026, 10, 3, 12)
            use("en_US")
            compare(HealthText.longDayText(d), "Tuesday, Nov 3")
            use("en_GB")
            compare(HealthText.longDayText(d), "Tuesday 3 Nov")
            use("ja_JP")
            compare(HealthText.longDayText(d), DateFormat.format(d, "MMMEEEEd", "ja_JP"))
            verify(HealthText.longDayText(d).indexOf("11月3日") === 0, HealthText.longDayText(d))
        }
    }
}
