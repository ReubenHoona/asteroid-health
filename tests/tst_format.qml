/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * HealthFormat.js and the wording of HealthText: stock's numbers and texts, with no screen.
 */

import QtQuick
import QtTest

import "../src/data"
import "../src/theme"
import "../src/data/HealthStats.js" as Stats
import "../src/data/HealthFormat.js" as F

TestCase {
    name: "HealthFormat"

    function test_goalState() {
        compare(F.goalState(6240, 10000).state, "left")
        compare(F.goalState(6240, 10000).amount, 3760)
        compare(F.goalState(10000, 10000).state, "met")
        compare(F.goalState(10120, 10000).state, "over")
        compare(F.goalState(10120, 10000).amount, 120)
        compare(F.goalState(-5, 10000).amount, 10000)
        compare(F.goalFraction(5000, 10000), 0.5)
        compare(F.goalFraction(15000, 10000), 1)
        compare(F.goalFraction(0, 0), 0)
    }

    function test_goalText() {
        compare(HealthText.goalText(6240, 10000), "3,760 left")
        compare(HealthText.goalText(10000, 10000), "Goal met")
        compare(HealthText.goalText(10120, 10000), "120 over goal")
    }

    // R5 E-10: the Morning Brief's order, its Today card's morning, the outro's line of the day
    function test_morningBrief() {
        compare(F.MORNING_PAGES.join(" "), "landing sleep exercise weather outro")
        verify(!F.morningCardShown(new Date(2026, 10, 25, 3, 59)))
        verify(F.morningCardShown(new Date(2026, 10, 25, 4, 0)))
        verify(F.morningCardShown(new Date(2026, 10, 25, 11, 59)))
        verify(!F.morningCardShown(new Date(2026, 10, 25, 12, 0)))
        compare(F.outroLine(new Date(2026, 0, 1, 8, 0)), 0)
        compare(F.outroLine(new Date(2026, 0, 2, 23, 0)), 1)
        compare(F.outroLine(new Date(2026, 0, 6, 7, 0)), 0)
        // a day keeps its line whatever the hour
        compare(F.outroLine(new Date(2026, 10, 25, 0, 1)), F.outroLine(new Date(2026, 10, 25, 23, 59)))
        compare(HealthText.outroText(new Date(2026, 0, 1)), "Your progress starts today. Let’s go!")
        compare(HealthText.outroText(new Date(2026, 0, 5)), "It’s a new day—Let’s make well-being your top task.")
    }

    // R5 E-09: the cardio load's target and state words
    function test_cardioTexts() {
        compare(HealthText.cardioTargetText({ hasTarget: true, low: 32, high: 52, daysLeft: 0 }), "Target 32–52")
        compare(HealthText.cardioTargetText({ hasTarget: false, daysLeft: 5 }), "See target load in 5 days")
        compare(HealthText.cardioTargetText({ hasTarget: false, daysLeft: 1 }), "See target load in 1 day")
        compare(HealthText.cardioTargetText(null), "")
        compare(HealthText.cardioStateText({ state: "in" }), "In target")
        compare(HealthText.cardioStateText({ state: "above" }), "Above target")
        compare(HealthText.cardioStateText({ state: "below" }), "Below target")
        compare(HealthText.cardioStateText({ state: "" }), "")
    }

    // R5 E-18: the main goal of another type than steps (stock's PrimaryGoalType)
    function test_mainGoal() {
        compare(F.goalType("floors"), "floors")
        compare(F.goalType("sleep"), "steps")
        compare(F.goalType(undefined), "steps")
        var s = { energyKcal: 1234.4, distanceM: 3520, floors: 7, azm: 12 }
        compare(F.goalValue("steps", s, 6240), 6240)
        compare(F.goalValue("calories", s, 6240), 1234.4)
        compare(F.goalValue("distance", s, 6240), 3520)
        compare(F.goalValue("floors", s, 6240), 7)
        compare(F.goalValue("azm", s, 6240), 12)
        compare(F.goalValue("azm", {}, 6240), 0)
        compare(F.goalCardKey("calories"), "energy")
        compare(F.goalCardKey("azm"), "azm")
        compare(F.goalCardKey("x"), "steps")
        compare(F.goalIcon("floors"), "eos-health-floors")
        compare(F.goalIcon("calories"), "eos-health-energy")
        compare(HealthText.goalText(7, 10, "floors"), "3 left")
        compare(HealthText.goalText(1234.4, 2000, "calories"), "766 left")
        // a distance in the user's unit, the distance to go rounded up to two decimals (R17 PH-W1, D/xmi.java:85-99)
        var u = HealthText.imperial ? " mi" : " km"
        compare(HealthText.goalText(3520, 8047, "distance"), (HealthText.imperial ? "2.82" : "4.53") + u + " left")
        compare(HealthText.goalText(8050, 8047, "distance"), "Goal met")
        compare(HealthText.goalText(9050, 8047, "distance"), (HealthText.imperial ? "0.62" : "1.00") + u + " over goal")
        compare(HealthText.goalValueText("distance", 3520), HealthText.distanceText(3520))
        compare(HealthText.goalValueText("calories", 1234.4), "1,234")
        compare(HealthText.goalValueText("steps", 6240), "6,240")
        compare(HealthText.goalCaption("azm"), "Active Zone Minutes")
        compare(HealthText.goalCaption("calories"), "Energy burned")
        compare(HealthText.goalCaption(undefined), "Steps")
    }

    // R17 PH-W1: stock's distance goal words (D/xmi.java:85-99): the distance to go in km or mi, rounded up to
    // two decimals; nothing to go after rounding is "Goal met"; past the goal "over goal" by its size
    function test_distanceGoalState() {
        var g = F.distanceGoalState(3520, 8047, false)       // 4.527 km to go
        compare(g.state, "left")
        compare(g.amount, 4.53)
        compare(g.unit, "km")
        compare(F.distanceGoalState(3530, 8047, false).amount, 4.52)   // 4.517: up, not to the nearest
        compare(F.distanceGoalState(3537, 8047, false).amount, 4.51)   // exactly 4.51 stays
        compare(F.distanceGoalState(8046, 8047, false).amount, 0.01)   // a metre to go is 0.01
        compare(F.distanceGoalState(8047, 8047, false).state, "met")
        compare(F.distanceGoalState(8050, 8047, false).state, "met")   // -0.003 rounds up to 0
        g = F.distanceGoalState(9050, 8047, false)                     // -1.003
        compare(g.state, "over")
        compare(g.amount, 1)
        g = F.distanceGoalState(3520, 8047, true)                      // 2.8129 mi to go
        compare(g.amount, 2.82)
        compare(g.unit, "mi")
        compare(F.distanceGoalState(0, 5000, true).amount, 3.11)       // 3.1069 mi
        compare(F.distanceGoalState(-50, 5000, false).amount, 5)       // a missing value counts as 0
    }

    // R17 PH-W1: a card's ring and words: 6,000 of 10,000 steps is a 0.6 ring and "4,000 left"
    function test_activityCardGoal() {
        compare(F.goalFraction(6000, 10000), 0.6)
        compare(HealthText.goalText(6000, 10000, "steps"), "4,000 left")
        compare(HealthText.goalText(10000, 10000, "steps"), "Goal met")
        compare(HealthText.goalText(10250, 10000, "steps"), "250 over goal")
        compare(HealthText.goalText(22, 22, "azm"), "Goal met")
        compare(HealthText.goalText(2400, 2000, "calories"), "400 over goal")
    }

    function test_hourly() {
        compare(F.hourlyState(3, 9).state, "progress")
        compare(F.hourlyState(9, 9).state, "done")
        compare(F.hourlyState(0, 0).state, "progress")
        compare(HealthText.hourlyText(3, 9), "3 of 9 hr")
        compare(HealthText.hourlyText(9, 9), "Completed today")
    }

    function test_distance() {
        compare(F.distance(3520, false).unit, "km")
        compare(F.distance(3520, false).value, 3.52)
        compare(F.distance(1609.344, true).unit, "mi")
        compare(F.distance(1609.344, true).value, 1)
        compare(F.distance(-4, false).value, 0)
        compare(F.distanceText(3520, false, Qt.locale("en_GB")), "3.52 km")
        compare(F.distanceText(8046.72, true, Qt.locale("en_US")), "5.00 mi")
    }

    function test_energy() {
        compare(F.energyValue(1492.4), 1492)
        compare(F.energyValue(1492.5), 1493)
        compare(F.energyValue(undefined), 0)
    }

    function days(list) {
        return list.map(function(v, i) { return { date: new Date(2026, 10, 7 + i, 12), summary: v } })
    }

    function hours(at, steps) {
        var h = []
        for (var i = 0; i < 24; i++)
            h.push(i === at ? steps : 0)
        return h
    }

    function test_bestDayAndHour() {
        var d = days([{ steps: 4100, distanceM: 2900, hourSteps: hours(9, 1500) },
                      { steps: 12034, distanceM: 8470, hourSteps: hours(18, 2400) },
                      { steps: 0, distanceM: 0, hourSteps: hours(0, 0) },
                      { steps: 6500, distanceM: 4600, hourSteps: hours(12, 900) }])
        var b = F.best(d)
        compare(b.day.steps, 12034)
        compare(b.day.date.getDate(), 8)
        compare(b.day.distanceM, 8470)
        compare(b.hour.steps, 2400)
        compare(b.hour.hour, 18)
        compare(b.hour.date.getDate(), 8)
        // the hour's distance: the day's, in proportion
        verify(Math.abs(b.hour.distanceM - 8470 * 2400 / 12034) < 1e-6)
        compare(F.averageSteps(d), Math.round((4100 + 12034 + 6500) / 3))
        // a tie goes to the later day
        var t = F.best(days([{ steps: 500, distanceM: 1, hourSteps: hours(8, 500) }, { steps: 500, distanceM: 1, hourSteps: hours(9, 500) }]))
        compare(t.day.date.getDate(), 8)
        compare(t.hour.hour, 9)
        // nothing walked: no best day, no best hour ('No best hour value'), no average
        var none = F.best(days([{ steps: 0, hourSteps: hours(0, 0) }, {}]))
        compare(none.day, null)
        compare(none.hour, null)
        compare(F.averageSteps(days([{ steps: 0 }])), -1)
        compare(F.best([]).day, null)
    }

    function test_range() {
        compare(F.range(58, 112, 40).has, true)
        compare(F.range(58, 112, 40).low, "58")
        compare(F.range(58, 112, 40).high, "112")
        compare(F.range(0, 0, 0).has, false)
        compare(F.range(0, 0, 0).low, "- -")
        compare(HealthText.none, "- -")
    }

    function test_zones() {
        var z = F.zoneMinutes({ zoneLight: 86, zoneModerate: 11, zoneVigorous: 30, zonePeak: 2 })
        compare(z.total, 129)
        compare(F.zoneMinutes(null).total, 0)
    }

    function test_minuteMeans() {
        var m = F.minuteMeans([{ t: 600, v: 60 }, { t: 630, v: 70 }, { t: 700, v: 80 }, { t: 3600, v: 90 }])
        compare(m.length, 3)
        compare(m[0].t, 600)
        compare(m[0].v, 65)
        compare(m[1].t, 660)
        compare(m[1].v, 80)
        compare(m[2].v, 90)
        compare(F.minuteMeans([]).length, 0)
    }

    function test_restingAverage() {
        compare(F.restingAverage([{ resting: 52 }, { resting: -1 }, { resting: 55 }]), 54)
        compare(F.restingAverage([{ resting: -1 }]), -1)
    }

    function test_durations() {
        compare(F.hoursMinutes(432).hours, 7)
        compare(F.hoursMinutes(432).minutes, 12)
        compare(HealthText.durationText(432), "7 hr 12 min")
        compare(HealthText.durationText(420), "7 hr")
        compare(HealthText.durationText(45), "45 min")
        compare(HealthText.durationText(0), "0 min")
    }

    function test_dayText() {
        var today = new Date(2026, 10, 13, 12)
        compare(HealthText.dayText(today, today), "Today")
        compare(HealthText.dayText(new Date(2026, 10, 12, 12), today), "Yesterday")
        compare(HealthText.dayText(new Date(2026, 10, 10, 12), today), new Date(2026, 10, 10).toLocaleDateString(Qt.locale(), "dddd"))
        compare(HealthText.weekText(today, today), "Last 7 days")
        // R22-C (p-l10n WO-10): ICU's interval of the week's first and last day (tst_r22c_dates has the locales)
        var w = HealthText.weekText(new Date(2026, 10, 9, 12), today)
        verify(w.length > 4 && w.indexOf(" - ") < 0 && w.indexOf("9") >= 0, w)
    }

    function test_age() {
        var now = Date.UTC(2026, 10, 13, 5, 0, 0)
        compare(HealthText.ageText(now / 1000 - 20, now), "Just now")
        compare(HealthText.ageText(now / 1000 - 5 * 60 - 10, now), "5 min ago")
        compare(HealthText.ageText(now / 1000 - 59 * 60, now), "59 min ago")
    }

    // M4 WO-13: the skin temperature variation's numbers and words
    function test_skinTemp() {
        compare(F.skinTempDelta(0.31, false), 0.3)
        compare(F.skinTempDelta(-0.26, false), -0.3)
        compare(F.skinTempDelta(0.5, true), 0.9)
        compare(F.skinTempDelta(-1.14, true), -2.1)
        compare(HealthText.skinTempValueText(0.31, false), "0.3°C")
        compare(HealthText.skinTempValueText(-0.26, true), "-0.5°F")
        compare(F.skinTempHasValue("inRange"), true)
        compare(F.skinTempHasValue("calibrating"), false)
        compare(F.skinTempIcon("aboveRange"), "eos-health-skintemp-up")
        compare(F.skinTempIcon("belowRange"), "eos-health-skintemp-down")
        compare(F.skinTempIcon("tracking"), "eos-health-skintemp")
        var week = [{ hasVariation: false }, { hasVariation: true, devC: 0.1, loC: -0.5, hiC: 0.5, state: "inRange" },
                    { hasVariation: true, devC: 1.14, loC: -0.5, hiC: 0.5, state: "aboveRange" }]
        compare(F.skinTempInRange(week).inRange, 1)
        compare(F.skinTempInRange(week).total, 2)
        compare(F.skinTempTicks(week, false), [-2, 0, 2])
        compare(F.skinTempTicks([{ hasVariation: true, devC: 0.2, loC: -0.6, hiC: 0.6 }], false), [-1, 0, 1])
        compare(F.skinTempTicks(week, true), [-3, 0, 3])
        compare(F.skinTempTicks([], false), [-1, 0, 1])
        compare(HealthText.skinTempStateText({ state: "inRange" }), "In range")
        compare(HealthText.skinTempStateText({ state: "aboveRange" }), "Above range")
        compare(HealthText.skinTempStateText({ state: "belowRange" }), "Below range")
        compare(HealthText.skinTempStateText({ state: "calibrating", nightsLeft: 3 }), "Wear to sleep 3 more times")
        compare(HealthText.skinTempStateText({ state: "calibrating", nightsLeft: 1 }), "Wear to sleep one more time")
        compare(HealthText.skinTempStateText({ state: "tracking" }), "Tracking…")
        compare(HealthText.skinTempStateText({ state: "analyzing" }), "Analyzing…")
        compare(HealthText.skinTempStateText({ state: "noData" }), "Wear your watch to sleep")
        compare(HealthText.skinTempStateText(undefined), "Wear your watch to sleep")
        compare(HealthText.skinTempExplanation("calibrating"),
                "Skin temperature variation is the fluctuation in temperature taken from your wrist while you sleep")
        compare(HealthText.skinTempExplanation("aboveRange"), "May be associated with warmer surroundings or other factors")
        compare(HealthText.skinTempExplanation("belowRange"), "May be associated with cooler surroundings or other factors")
        compare(HealthText.skinTempExplanation("inRange"), "")
    }

    // R19 PH-W3: stock's heart rate card arc (D/ydl.java:631-685, D/uib.java:68-87, D/tzc.java:39-43). A profile with
    // a resting 60 and a maximum 180 bpm: the zones start at 108 (40 % of the reserve), 132 (60 %) and 162 (85 %)
    function test_heartZoneArc() {
        function arc(bpm) { return F.heartZoneArc(bpm, 60, 180) }
        function lit(a) { return a.segments.map(function (s) { return s ? 1 : 0 }).join("") }
        // no reading: no zone, nothing lit, no place on the arc (stock: "- -" and no chip)
        compare(arc(0).zone, -1)
        compare(lit(arc(0)), "0000")
        compare(arc(0).progress, 0)
        // at or below resting: the Light zone, at the arc's start (stock: progress 0 draws no arc, the chip stays)
        compare(arc(55).zone, 0)
        compare(lit(arc(55)), "1000")
        compare(arc(55).progress, 0)
        compare(arc(60).progress, 0)
        // each zone lights the segments up to its own, and the reading sits in its zone's quarter of the arc at its
        // share of the zone's range (uim.a(): the four zone progresses summed, over 4)
        compare(arc(84).zone, 0)
        fuzzyCompare(arc(84).progress, 0.125, 1e-9)
        compare(arc(107).zone, 0)
        compare(arc(108).zone, 1)
        compare(lit(arc(108)), "1100")
        fuzzyCompare(arc(108).progress, 0.25, 1e-9)
        fuzzyCompare(arc(120).progress, 0.375, 1e-9)
        compare(arc(131).zone, 1)
        compare(arc(132).zone, 2)
        compare(lit(arc(147)), "1110")
        fuzzyCompare(arc(147).progress, 0.625, 1e-9)
        compare(arc(161).zone, 2)
        compare(arc(162).zone, 3)
        compare(lit(arc(171)), "1111")
        fuzzyCompare(arc(171).progress, 0.875, 1e-9)
        // above the maximum: the end of the arc (stock takes min(bpm, max))
        compare(arc(200).zone, 3)
        fuzzyCompare(arc(200).progress, 1, 1e-9)
        // the zone is sensorlogd's own (metrics/healthMetrics.cpp zoneForBpm): the share of the reserve
        compare(F.heartZoneArc(100, 52, 180).zone, 0)
        compare(F.heartZoneArc(104, 52, 180).zone, 1)
        // the chip of each zone (TodayBadgeTypeUiModel), none without a reading
        compare(F.heartZoneBadge(-1), "")
        compare([0, 1, 2, 3].map(F.heartZoneBadge).join(" "),
                "HEART_RATE_ZONE_LIGHT HEART_RATE_ZONE_MODERATE HEART_RATE_ZONE_VIGOROUS HEART_RATE_ZONE_PEAK")
        // the zone names as the chip says them (stock getZoneNameStringId: 0x7f14093f, 0x7f140942, 0x7f14094b, 0x7f140945)
        compare([0, 1, 2, 3].map(HealthText.zoneName).join("|"), "Light|Moderate|Vigorous|Peak")
    }

    // R19 PH-W3: stock's skin temperature card arc (D/acbf.java:596-623, D/aafz.java): three segments, the range in the
    // middle; in range a marker at the night's place in it (a third of the arc wide), else the side it is on
    function test_skinTempArc() {
        function lit(a) { return a.segments.map(function (s) { return s ? 1 : 0 }).join("") }
        var inRange = F.skinTempArc({ state: "inRange", devC: 0.31, loC: -0.6, hiC: 0.6 })
        compare(lit(inRange), "010")
        compare(inRange.tone, "inRange")
        fuzzyCompare(inRange.marker, 1 / 3 + 0.91 / 1.2 / 3, 1e-9)
        compare(inRange.progress, -1)
        fuzzyCompare(F.skinTempArc({ state: "inRange", devC: -0.6, loC: -0.6, hiC: 0.6 }).marker, 1 / 3, 1e-9)
        fuzzyCompare(F.skinTempArc({ state: "inRange", devC: 0.6, loC: -0.6, hiC: 0.6 }).marker, 2 / 3, 1e-9)
        // a range that does not hold the value: the middle lit, no colour, no marker (stock's vhv fallback)
        var odd = F.skinTempArc({ state: "inRange", devC: 0.7, loC: -0.6, hiC: 0.6 })
        compare(lit(odd), "010")
        compare(odd.tone, "")
        compare(odd.marker, -1)
        var above = F.skinTempArc({ state: "aboveRange", devC: 1.14, loC: -0.5, hiC: 0.5 })
        compare(lit(above), "001")
        compare(above.tone, "aboveRange")
        compare(above.marker, -1)
        var below = F.skinTempArc({ state: "belowRange", devC: -0.9, loC: -0.5, hiC: 0.5 })
        compare(lit(below), "100")
        compare(below.tone, "belowRange")
        // no night to show yet: the three segments unlit (aaea, aaec, aaeb)
        compare(lit(F.skinTempArc({ state: "calibrating", nightsLeft: 2 })), "000")
        compare(lit(F.skinTempArc({ state: "noData" })), "000")
        compare(lit(F.skinTempArc(undefined)), "000")
        // tracking and analyzing: stock's score arc in its Loading state (via, Loading: aafz.d); R25-F: drawn as stock's
        // Loading comet (MetricCard.loading), no ring
        compare(F.skinTempArc({ state: "tracking" }).segments.length, 0)
        compare(F.skinTempArc({ state: "tracking" }).progress, -1)
        compare(F.skinTempArc({ state: "tracking" }).loading, true)
        compare(F.skinTempArc({ state: "analyzing" }).loading, true)
    }

    // R19 PH-W2: the badges of the Today cards (TodayBadgeTypeUiModel) and their chip colours
    function test_badges() {
        compare(F.goalBadge(6240, 10000), "DEFAULT")
        compare(F.goalBadge(10000, 10000), "GOAL_MET")
        compare(F.goalBadge(10120, 10000), "GOAL_MET")
        compare(F.goalBadge(0, 0), "GOAL_MET")              // stock: a goal of 0 is met (only a goal below 0 is none)
        compare(F.goalBadge(5, -1), "DEFAULT")
        compare(F.hourlyBadge(8, 9), "DEFAULT")
        compare(F.hourlyBadge(9, 9), "GOAL_MET")
        compare(F.sleepBadge({ valid: false }), "DEFAULT")
        compare(F.sleepBadge(undefined), "DEFAULT")
        compare(["Excellent", "Good", "Fair", "Poor"].map(function (l) { return F.sleepBadge({ valid: true, scoreLabel: l }) }).join(" "),
                "SLEEP_EXCELLENT SLEEP_GOOD SLEEP_FAIR SLEEP_POOR")
        compare(F.sleepBadge({ valid: true, scoreLabel: "" }), "")
        compare(F.cardioBadge({ hasTarget: false, load: 40 }), "")
        compare(F.cardioBadge({ hasTarget: true, load: 40, low: 50, high: 90 }), "DEFAULT")
        compare(F.cardioBadge({ hasTarget: true, load: 50, low: 50, high: 90 }), "GOAL_MET")
        compare(F.cardioBadge({ hasTarget: true, load: 91, low: 50, high: 90 }), "DEFAULT")
        function chip(type) {
            var b = HealthPalette.badge(type)
            return b ? (String(b.bg) + "/" + String(b.fg)).toUpperCase() : "none"
        }
        compare(chip("DEFAULT"), "#7FCFFF/#001D35")
        compare(chip("GOAL_MET"), "#6DD58C/#072711")
        compare(chip("SLEEP_EXCELLENT"), "#54D071/#002110")
        compare(chip("SLEEP_GOOD"), "#90BAFF/#001944")
        compare(chip("SLEEP_FAIR"), "#FFBA2B/#271900")
        compare(chip("SLEEP_POOR"), "#FF8B5B/#380C00")
        compare(chip("SLEEP_GOAL_NOT_MET"), "#FFBA2B/#271900")
        compare(chip("SLEEP_GOAL_NOT_SET"), "#FF8B5B/#380C00")
        compare(chip("HEART_RATE_ZONE_PEAK"), "#E46962/#410E0B")
        compare(chip(""), "none")
    }

    function test_weather() {
        compare(F.weatherIcon(800), "ios-sunny-outline")
        compare(F.weatherIcon(801), "ios-partly-sunny-outline")
        compare(F.weatherIcon(804), "ios-cloudy-outline")
        compare(F.weatherIcon(500), "ios-rainy-outline")
        compare(F.weatherIcon(511), "ios-snow-outline")
        compare(F.weatherIcon(601), "ios-snow-outline")
        compare(F.weatherIcon(211), "ios-thunderstorm-outline")
        compare(F.weatherIcon(0), "ios-alert-outline")
        compare(F.temperature(295, false), 22)
        compare(F.temperature(285, true), 54)
        compare(F.temperature(295.5, false), 23)
    }
}
