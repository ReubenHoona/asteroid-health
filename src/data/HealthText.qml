/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma Singleton

import QtQuick
import org.asteroid.controls
import org.asteroid.utils

import "HealthStats.js" as Stats
import "HealthFormat.js" as Format

/*
 * The words of the Health screens that depend on a number: stock's wording (the strings of the
 * Fitbit app of CP3A, cited per text), in the user's language, and times in the user's 12 or
 * 24 hour format (TimeFormat, health-fitness-13). R22-C (p-l10n WO-10): dates in the locale's own order from ICU
 * skeletons (TimeFormat.date, DateFormat.formatRange: qml-asteroid's, as stock's DateFormat.getInstanceForSkeleton and
 * DateUtils), never a fixed "d MMM".
 */
QtObject {
    readonly property var locale: Qt.locale()
    // a missing value: 0x7f14036a
    readonly property string none: "- -"
    // the phone app that holds the rest of the data (stock: 'open the Google Health mobile app'); ours
    // is the one that syncs the watch
    readonly property string phoneApp: "Gadgetbridge"

    function number(n) {
        return Math.round(n).toLocaleString(locale, "f", 0)
    }

    // the main goal's subtitle (health-fitness-02): '%1$s left' / 'Goal met' / '%1$s over goal'
    // (plurals 0x7f120121, 0x7f1404d0 'Goal met!' is the celebration; 0x7f140dbf, 0x7f140dd7); the amount in the
    // main goal's unit (R5 E-18: type, steps by default; a distance in metres is written in the locale's unit).
    // R17 PH-W1: also the Today cards' (D/aflu.java:384-397, plurals 0x7f120124); a distance as stock's
    // (D/xmi.java:85-99): the distance to go in the user's unit, rounded up to two decimals
    function goalText(steps, goal, type) {
        var distance = Format.goalType(type) === "distance"
        var g = distance ? Format.distanceGoalState(steps, goal, imperial) : Format.goalState(steps, goal)
        var amount = distance ? g.amount.toLocaleString(locale, "f", 2) + " " + g.unit : number(g.amount)
        if (g.state === "left")
            //% "%1 left"
            //: %1 is a number of steps
            return qsTrId("id-goal-left").arg(amount)
        if (g.state === "met")
            //% "Goal met"
            return qsTrId("id-goal-met")
        //% "%1 over goal"
        //: %1 is a number of steps
        return qsTrId("id-goal-over").arg(amount)
    }

    // the main goal's value in its ring (R5 E-18): steps, Cal, floors and minutes as whole numbers, a distance with
    // two decimals and its unit
    function goalValueText(type, value) {
        if (Format.goalType(type) === "distance")
            return distanceText(value)
        return number(value)
    }
    // the main goal's name under its value: the Today card's title of its metric
    function goalCaption(type) {
        switch (Format.goalType(type)) {
        case "calories": return qsTrId("id-energy-burned")
        case "distance": return qsTrId("id-distance")
        case "floors": return qsTrId("id-floors")
        case "azm": return qsTrId("id-azm")
        }
        return qsTrId("id-steps")
    }

    // the Morning Brief's outro (R5 E-10): one of stock's five lines (0x7f140b00-04), Format.outroLine of the day
    function outroText(date) {
        switch (Format.outroLine(date)) {
        //% "Your progress starts today. Let’s go!"
        case 0: return qsTrId("id-morning-outro-0")
        //% "Let’s make well-being a top priority. Check out your stats."
        case 1: return qsTrId("id-morning-outro-1")
        //% "How are you feeling? Start with some stats."
        case 2: return qsTrId("id-morning-outro-2")
        //% "Your day awaits. Let’s make it count!"
        case 3: return qsTrId("id-morning-outro-3")
        }
        //% "It’s a new day—Let’s make well-being your top task."
        return qsTrId("id-morning-outro-4")
    }

    // Cardio load (R5 E-09): the target ('Target %1$d–%2$d' 0x7f140138) or, while there is none, the days still
    // needed for one ('See target load in %d days', plurals 0x7f120006); the day against it ('In target' 0x7f140141,
    // 'Above target' 0x7f140137, 'Below target': the words of 0x7f14090d)
    function cardioTargetText(c) {
        if (!c)
            return ""
        if (c.hasTarget)
            //% "Target %1–%2"
            //: %1 and %2 are the ends of the day's target cardio load
            return qsTrId("id-cardio-target").arg(number(c.low)).arg(number(c.high))
        if (c.daysLeft === 1)
            //% "See target load in 1 day"
            return qsTrId("id-cardio-target-in-a-day")
        //% "See target load in %1 days"
        //: %1 is a number of days with a cardio load still needed for a target
        return qsTrId("id-cardio-target-in-days").arg(c.daysLeft)
    }
    function cardioStateText(c) {
        switch (c ? c.state : "") {
        //% "In target"
        case "in": return qsTrId("id-cardio-in-target")
        //% "Above target"
        case "above": return qsTrId("id-cardio-above-target")
        //% "Below target"
        case "below": return qsTrId("id-cardio-below-target")
        }
        return ""
    }

    // the sleep goal under the Sleep card and the Sleep page's night (stock's card, aarf.java:441: 'Goal: %1$s',
    // 0x7f140127, with the goal's duration)
    function sleepGoalText(minutes) {
        //% "Goal: %1"
        //: %1 is the sleep goal, a duration ("8 hr")
        return qsTrId("id-sleep-goal").arg(durationText(minutes))
    }

    // R22-C (R19-C goalchip): the Sleep page's goal chip by its badge (Format.sleepGoalBadge; D/zni.java:672-692)
    function sleepGoalChipText(badge) {
        if (badge === "GOAL_MET")
            return qsTrId("id-goal-met")
        if (badge === "SLEEP_GOAL_NOT_MET")
            //% "Goal not met"
            return qsTrId("id-sleep-goal-not-met")
        //% "No goal set"
        return qsTrId("id-sleep-no-goal")
    }

    // Hourly activity's subtitle: '%1$d of %2$d hr' / 'Completed today' (0x7f140c82)
    function hourlyText(met, total) {
        var h = Format.hourlyState(met, total)
        if (h.state === "done")
            //% "Completed today"
            return qsTrId("id-hourly-done")
        //% "%1 of %2 hr"
        //: %1 is the hours of this day with 250 steps, %2 the hours that count (9)
        return qsTrId("id-hourly-progress").arg(h.met).arg(h.total)
    }

    // when the latest heart rate was taken: 'Just now', '5 min ago', else the time of day
    function ageText(timeSec, nowMs) {
        var m = Stats.minutesAgo(timeSec, nowMs / 1000)
        if (m < 1)
            //% "Just now"
            return qsTrId("id-hr-just-now")
        if (m < 60)
            //% "%1 min ago"
            //: %1 is a number of minutes
            return qsTrId("id-hr-min-ago").arg(m)
        return TimeFormat.time(new Date(timeSec * 1000))
    }

    // R19 PH-W3: a heart rate zone's name, 0 Light .. 3 Peak, as the Today card's chip says it (stock
    // HeartRateZone.getZoneNameStringId: 0x7f14093f, 0x7f140942, 0x7f14094b, 0x7f140945; the heart rate page's ids)
    function zoneName(zone) {
        switch (zone) {
        case 0:
            //% "Light"
            return qsTrId("id-zone-light")
        case 1:
            //% "Moderate"
            return qsTrId("id-zone-moderate")
        case 2:
            //% "Vigorous"
            return qsTrId("id-zone-vigorous")
        case 3:
            //% "Peak"
            return qsTrId("id-zone-peak")
        }
        return ""
    }

    // the distance with its unit: qml-asteroid's UnitSystem, the rule of every app (R20-B): the phone's unit system
    // (R5 E-35; asteroid-btsyncd keeps it at settings/imperial-units), else the time zone's country, else the
    // language's region; imperial for US, LR and MM only, as stock (the account's units, else the locale's country)
    function distanceText(metres) {
        return Format.distanceText(metres, imperial, locale)
    }
    readonly property bool imperial: UnitSystem.imperial()

    // "7 hr 12 min", "7 hr", "45 min"
    function durationText(minutes) {
        var hm = Format.hoursMinutes(minutes)
        if (hm.hours === 0)
            //% "%1 min"
            //: %1 is a number of minutes
            return qsTrId("id-duration-min").arg(hm.minutes)
        if (hm.minutes === 0)
            //% "%1 hr"
            //: %1 is a number of hours
            return qsTrId("id-duration-hr").arg(hm.hours)
        //% "%1 hr %2 min"
        //: %1 is a number of hours, %2 of minutes
        return qsTrId("id-duration-hr-min").arg(hm.hours).arg(hm.minutes)
    }

    // 'Today', 'Yesterday', the weekday of this week, else the date as stock writes a day (D/aibv.java D(): the skeleton
    // "MMMEd": "Mon 3 Nov" in en_GB, "Mon, Nov 3" in en_US, "11月3日(月)" in ja)
    function dayText(d, today) {
        switch (Stats.dayKind(d, today)) {
        case 0:
            //% "Today"
            return qsTrId("id-today")
        case 1:
            //% "Yesterday"
            return qsTrId("id-yesterday")
        case 2: case 3: case 4: case 5: case 6:
            return TimeFormat.date(d, "EEEE")
        default:
            return TimeFormat.date(d, "MMMEd")
        }
    }

    // a day with its full weekday, in the locale's order (the skeleton "MMMEEEEd": "Monday 3 Nov" in en_GB, "Monday,
    // Nov 3" in en_US): the Steps page's best day
    function longDayText(d) {
        return TimeFormat.date(d, "MMMEEEEd")
    }

    // M4 WO-13: the Skin temp variation card's word for its state (stock aanu.java e(): 'In range' 0x7f1409bc,
    // 'Above range' 0x7f140022, 'Below range' 0x7f140095, plurals 0x7f12013b 'Wear to sleep one more time' /
    // '... %1$d more times', 'Tracking…' 0x7f140cee, 'Analyzing…' 0x7f140ce3, 'Wear your watch to sleep' 0x7f140b87)
    function skinTempStateText(view) {
        switch (view ? view.state : "") {
        case "inRange":
            //% "In range"
            return qsTrId("id-in-range")
        case "aboveRange":
            //% "Above range"
            return qsTrId("id-above-range")
        case "belowRange":
            //% "Below range"
            return qsTrId("id-below-range")
        case "calibrating":
            if (view.nightsLeft === 1)
                //% "Wear to sleep one more time"
                return qsTrId("id-wear-to-sleep-one-more")
            //% "Wear to sleep %1 more times"
            //: %1 is a number of nights (2 or more)
            return qsTrId("id-wear-to-sleep-more").arg(view.nightsLeft)
        case "tracking":
            //% "Tracking…"
            return qsTrId("id-tracking")
        case "analyzing":
            //% "Analyzing…"
            return qsTrId("id-analyzing")
        default:
            //% "Wear your watch to sleep"
            return qsTrId("id-wear-to-sleep")
        }
    }

    // the line under the state on its page (stock aage.java: 0x7f140eaa while the baseline is made, 0x7f140023
    // above the range, 0x7f140096 below it)
    function skinTempExplanation(state) {
        if (state === "calibrating")
            //% "Skin temperature variation is the fluctuation in temperature taken from your wrist while you sleep"
            return qsTrId("id-skin-temp-explained")
        if (state === "aboveRange")
            //% "May be associated with warmer surroundings or other factors"
            return qsTrId("id-skin-temp-warmer")
        if (state === "belowRange")
            //% "May be associated with cooler surroundings or other factors"
            return qsTrId("id-skin-temp-cooler")
        return ""
    }

    // a variation with its unit, one decimal: "0.4°C", "-0.3°C" (stock 0x7f140953 '%1$.1f%2$s', 0x7f1408fc/fd)
    function skinTempValueText(c, fahrenheit) {
        return Format.skinTempDelta(c, fahrenheit).toLocaleString(locale, "f", 1) + (fahrenheit ? "°F" : "°C")
    }

    // a week: 'Last 7 days' when it ends today, else its first and last day as a range in the locale's way (ICU's
    // interval format, as stock's DateUtils.formatDateRange: "3–9 Nov", "Oct 28 – Nov 3", "11月3日～9日")
    function weekText(end, today) {
        if (Stats.daysBetween(end, today) === 0)
            //% "Last 7 days"
            return qsTrId("id-last-7-days")
        return DateFormat.formatRange(Stats.addDays(end, -6), end, "MMMd", TimeFormat.locale ? TimeFormat.locale.name : "")
    }
}
