/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

/*
 * What the Health cards and detail pages say about their numbers (health-fitness-02, -08, -09).
 * Plain functions of numbers, so tests can run them without a screen: the texts themselves
 * (translated) are made by the pages from the states returned here.
 */

.pragma library
.import "HealthStats.js" as Stats

/* The steps against the goal, as the main goal card says it: "left" (goal - steps), "met" (the
 * goal exactly) and "over" (steps - goal). Stock '%1$s left' / 'Goal met' / '%1$s over goal'. */
// ---- Exercise days (M4 WO-10) ----
// the goal without the account's: stock 'new tuk(0, 3)' (ttd.java:168)
var EXERCISE_DAYS_GOAL = 3

// local midnight of the Monday of a time's week (ms): the week of sensorlogd's Active Zone Minutes
function weekStartMs(ms) {
    var d = new Date(ms)
    return new Date(d.getFullYear(), d.getMonth(), d.getDate() - (d.getDay() + 6) % 7).getTime()
}

// The week of workouts (WorkoutLoader rows of the week that starts at weekStart, ms): the days with one
// that ended (days[0] Monday), how many, and the totals of those workouts: active time (s), Active Zone
// Minutes, kcal and the time in the Moderate, Vigorous and Peak zones (s)
function exerciseWeek(list, weekStart) {
    var out = { done: 0, days: [false, false, false, false, false, false, false], count: 0, activeS: 0, azm: 0, kcal: 0,
                moderateS: 0, vigorousS: 0, peakS: 0 }
    var start = new Date(weekStart)
    for (var i = 0; list && i < list.length; i++) {
        var w = list[i]
        if (!w || w.ended === false || !(Number(w.startMs) > 0))
            continue
        var at = new Date(Number(w.startMs))
        var day = Math.round((new Date(at.getFullYear(), at.getMonth(), at.getDate()) -
                              new Date(start.getFullYear(), start.getMonth(), start.getDate())) / 86400000)
        if (day < 0 || day > 6)
            continue
        if (!out.days[day]) {
            out.days[day] = true
            out.done++
        }
        out.count++
        out.activeS += Number(w.activeS) || 0
        out.azm += Number(w.azm) || 0
        out.kcal += Number(w.kcal) || 0
        out.moderateS += Number(w.moderateS) || 0
        out.vigorousS += Number(w.vigorousS) || 0
        out.peakS += Number(w.peakS) || 0
    }
    return out
}

// the workouts of a list that ended and began on the day that starts at dayStart (ms), as listed (newest first)
function dayWorkouts(list, dayStart) {
    var s = new Date(dayStart)
    var end = new Date(s.getFullYear(), s.getMonth(), s.getDate() + 1).getTime()
    var out = []
    for (var i = 0; list && i < list.length; i++) {
        var w = list[i]
        if (w && w.ended !== false && Number(w.startMs) >= dayStart && Number(w.startMs) < end)
            out.push(w)
    }
    return out
}

function goalState(steps, goal) {
    steps = Math.max(0, Math.round(steps))
    goal = Math.max(1, Math.round(goal))
    if (steps < goal)
        return { state: "left", amount: goal - steps }
    if (steps === goal)
        return { state: "met", amount: 0 }
    return { state: "over", amount: steps - goal }
}

/* Morning Brief (R5 E-10). Stock's brief is pages in MorningBriefPagesOrder (MorningBriefPagesOrder.java: LANDING 0,
 * SLEEP 1, READINESS 2, HEALTH METRICS 3-4, EXERCISE 5, ACTIVITY PLANS 6, WEATHER 7, OUTRO 8); the ones this watch has
 * data for, in that order. The Today list's Morning Brief card (MorningBriefCardViewModel: "Morning Brief"
 * 0x7f140aff) shows in the morning: from 04:00 to 12:00, the launcher's morning (modescore.h MorningFromHour /
 * MorningToHour; guess: stock's card follows its brief). The outro's line is one of stock's five (0x7f140b00-04),
 * one a day. */
var MORNING_PAGES = ["landing", "sleep", "exercise", "weather", "outro"]
var MORNING_FROM_HOUR = 4
var MORNING_TO_HOUR = 12
function morningCardShown(date) {
    var h = date.getHours()
    return h >= MORNING_FROM_HOUR && h < MORNING_TO_HOUR
}
// which of the outro's five lines a day has (0..4): by the day of the year, so a day keeps its line
function outroLine(date) {
    var start = new Date(date.getFullYear(), 0, 1)
    var day = Math.round((new Date(date.getFullYear(), date.getMonth(), date.getDate()) - start) / 86400000)
    return day % 5
}

/* A distance goal's state as stock words it (D/xmi.java:85-99, R17 PH-W1): the distance still to go in the user's
 * unit, rounded up to two decimals; below zero "over goal" by its size, zero "Goal met". { state, amount (km or mi),
 * unit } */
function distanceGoalState(metres, goal, imperial) {
    var left = distance(goal, imperial).value - distance(metres, imperial).value
    // to a millionth of the unit first: a value such as 4.53 is not ceiled to 4.54 by a binary fraction
    var c = Math.ceil(Math.round(left * 1e6) / 1e4) / 100
    var unit = distance(0, imperial).unit
    if (c < 0)
        return { state: "over", amount: -c, unit: unit }
    if (c === 0)
        return { state: "met", amount: 0, unit: unit }
    return { state: "left", amount: c, unit: unit }
}

/* The ring of the main goal (R17 PH-W1: and of the activity cards): 0..1, a goal passed fills it */
function goalFraction(steps, goal) {
    return Math.max(0, Math.min(1, steps / Math.max(1, goal)))
}

/* The main goal (R5 E-18): stock's account has one primary goal of the types STEPS, CALORIES, DISTANCE, FLOORS and AZM
 * (PrimaryGoalType), set on the phone; sensorlogd's HealthMetricsLoader.mainGoal() reads it ({ type, target }). The
 * day's value of its metric (calories: the energy burned, kcal; distance: metres) from a day summary and the day's
 * steps, the Today card it stands for and its icon (the cards'). */
var GOAL_TYPES = ["steps", "calories", "distance", "floors", "azm"]
function goalType(type) {
    return GOAL_TYPES.indexOf(String(type)) >= 0 ? String(type) : "steps"
}
function goalValue(type, summary, steps) {
    var s = summary || {}
    switch (goalType(type)) {
    case "calories": return Math.max(0, s.energyKcal || 0)
    case "distance": return Math.max(0, s.distanceM || 0)
    case "floors": return Math.max(0, s.floors || 0)
    case "azm": return Math.max(0, s.azm || 0)
    }
    return Math.max(0, steps || 0)
}
function goalCardKey(type) {
    return { steps: "steps", calories: "energy", distance: "distance", floors: "floors", azm: "azm" }[goalType(type)]
}
function goalIcon(type) {
    return { steps: "eos-health-steps", calories: "eos-health-energy", distance: "eos-health-distance",
             floors: "eos-health-floors", azm: "eos-health-azm" }[goalType(type)]
}

/* Hourly activity: "progress" (hoursMet of hoursTotal) or "done" ('Completed today') once every
 * hour of the day's window has its 250 steps. */
function hourlyState(hoursMet, hoursTotal) {
    if (hoursTotal > 0 && hoursMet >= hoursTotal)
        return { state: "done", met: hoursMet, total: hoursTotal }
    return { state: "progress", met: hoursMet, total: hoursTotal }
}

/* A distance in metres as { value, unit, miles }: kilometres with two decimals, or miles with two
 * (imperial: HealthText.imperial, qml-asteroid's UnitSystem) */
function distance(metres, imperial) {
    var m = Math.max(0, metres || 0)
    if (imperial)
        return { value: m / 1609.344, unit: "mi", imperial: true }
    return { value: m / 1000, unit: "km", imperial: false }
}

/* A distance as text with the locale's decimal point: "3.52 km" */
function distanceText(metres, imperial, locale) {
    var d = distance(metres, imperial)
    return d.value.toLocaleString(locale, "f", 2) + " " + d.unit
}

/* Energy burned: whole kilocalories, the unit stock prints on its card ("Cal") */
function energyValue(kcal) {
    return Math.round(Math.max(0, kcal || 0))
}

/* The best day and the best hour of a list of days [{date, summary}] (summary: HealthMetricsLoader's
 * steps, distanceM, hourSteps[24]). Best day: the day with the most steps ({date, steps, distanceM},
 * null if no day has steps). Best hour: the hour of a day with the most steps ({date, hour, steps,
 * distanceM} - the distance by the day's stride: distance / steps -, null if none walked). Ties keep
 * the later day (the more recent one), as a list ordered by time. */
function best(days) {
    var day = null
    var hour = null
    for (var i = 0; i < days.length; i++) {
        var s = days[i].summary || {}
        var steps = s.steps || 0
        if (steps > 0 && (day === null || steps >= day.steps))
            day = { date: days[i].date, steps: steps, distanceM: s.distanceM || 0 }
        var hs = s.hourSteps || []
        for (var h = 0; h < hs.length; h++)
            if (hs[h] > 0 && (hour === null || hs[h] >= hour.steps))
                hour = { date: days[i].date, hour: h, steps: hs[h],
                         distanceM: steps > 0 ? (s.distanceM || 0) * hs[h] / steps : 0 }
    }
    return { day: day, hour: hour }
}

/* The average of the steps of the days of a week that have any (-1 if none) */
function averageSteps(days) {
    var sum = 0
    var n = 0
    for (var i = 0; i < days.length; i++) {
        var s = (days[i].summary || {}).steps || 0
        if (s > 0) {
            sum += s
            n++
        }
    }
    return n ? Math.round(sum / n) : -1
}

/* A heart rate range for 'Heart rate range': "58 - 112" or "- -" for no readings. The texts around it
 * ('%1$s - %2$s bpm') belong to the page; this gives the two numbers (strings) */
function range(min, max, count) {
    if (!(count > 0))
        return { has: false, low: "- -", high: "- -" }
    return { has: true, low: String(min), high: String(max) }
}

/* Minutes of a day spent in each zone as {light, moderate, vigorous, peak, total} from a summary */
function zoneMinutes(s) {
    var light = (s && s.zoneLight) || 0
    var moderate = (s && s.zoneModerate) || 0
    var vigorous = (s && s.zoneVigorous) || 0
    var peak = (s && s.zonePeak) || 0
    return { light: light, moderate: moderate, vigorous: vigorous, peak: peak, total: light + moderate + vigorous + peak }
}

/* The readings of a day as one value per minute: [{t (the minute's start, s), v (the mean bpm)}] */
function minuteMeans(points) {
    var out = []
    var cur = null
    var sum = 0
    var n = 0
    for (var i = 0; i < points.length; i++) {
        var minute = Math.floor(points[i].t / 60)
        if (cur !== minute) {
            if (cur !== null)
                out.push({ t: cur * 60, v: sum / n })
            cur = minute
            sum = 0
            n = 0
        }
        sum += points[i].v
        n++
    }
    if (cur !== null)
        out.push({ t: cur * 60, v: sum / n })
    return out
}

/* The mean of the resting heart rate of the days that have one (-1 if none): days is a list of the
 * HealthStats.heartRateDay summaries */
function restingAverage(days) {
    var sum = 0
    var n = 0
    for (var i = 0; i < days.length; i++)
        if (days[i].resting > 0) {
            sum += days[i].resting
            n++
        }
    return n ? Math.round(sum / n) : -1
}

/* Sleep as "7 hr 12 min": the hours and minutes of a number of minutes ({hours, minutes}) */
function hoursMinutes(min) {
    min = Math.max(0, Math.round(min || 0))
    return { hours: Math.floor(min / 60), minutes: min % 60 }
}

/* The weather condition group of an OpenWeather id as an icon name of the Weather app */
function weatherIcon(id) {
    id = Number(id)
    if (id >= 200 && id < 300) return "ios-thunderstorm-outline"
    if (id >= 300 && id < 400) return "ios-drizzle-outline"
    if (id === 511) return "ios-snow-outline"
    if (id >= 500 && id < 600) return "ios-rainy-outline"
    if (id >= 600 && id < 700) return "ios-snow-outline"
    if (id >= 700 && id < 800) return "ios-cloudy-outline"
    if (id === 800) return "ios-sunny-outline"
    if (id === 801) return "ios-partly-sunny-outline"
    if (id > 801 && id < 900) return "ios-cloudy-outline"
    return "ios-alert-outline"
}

/* M4 WO-13, the skin temperature variation (asteroid-sensorlogd metrics/skinTemp.h). A variation in deg C as the
   user's unit shows it, to one decimal (stock yqk.java k(): x 10, rounded); deg F: a difference, x 1.8 */
function skinTempDelta(c, fahrenheit) {
    var v = fahrenheit ? c * 9 / 5 : c
    return Math.round(v * 10) / 10
}

/* the states that show a night's value, with "Last sleep session" under it (stock: aadz, aaed, aadx) */
function skinTempHasValue(state) {
    return state === "inRange" || state === "aboveRange" || state === "belowRange"
}

/* the card's icon: a thermometer, with an arrow up above the range and down below it (stock's
   gs_thermometer_gain / _loss) */
function skinTempIcon(state) {
    if (state === "aboveRange")
        return "eos-health-skintemp-up"
    if (state === "belowRange")
        return "eos-health-skintemp-down"
    return "eos-health-skintemp"
}

/* R19 PH-W3: the arc round the card's thermometer as stock draws it (D/acbf.java:596-623 o(); D/aafz.java): three
   segments, the personal range the middle one. { segments: 3 booleans (empty: no range arc), tone: "inRange",
   "aboveRange", "belowRange" or "" (the arc's colour: HealthPalette.skinTemp), marker: 0..1 along the arc (-1: none),
   progress: 0 for a plain ring (else -1) }
     in range (aaed)  a range arc: the middle lit, the night's place in the range on it, from a third to two thirds
                      (|dev - lo| / |hi - lo| * 0.333 + 0.333, clamped); a range that does not hold the value: the
                      middle lit without a colour or a marker (stock's vhv fallback)
     above, below     a discrete arc (vhv): the last or the first segment lit (aadx: aafz.c; aadz: aafz.a)
     calibrating, no data (aaea, aaec; aaeb "Couldn't track")  the three segments unlit (aafz.e)
     tracking, analyzing (aaef, aady)  stock's score arc in its Loading state (aafz.d: via with vdf "Loading",
                      D/acbf.java:593-594); R25-F: drawn as stock draws that state (D/vdu.java D() -> d(): the comet
                      round the icon, loadingArc() below), { loading: true }, no ring */
function skinTempArc(view) {
    var state = view ? view.state : ""
    // R22-C: every state but "in range" with its value is one of stock's discrete segmented arcs (vhv: aafz.e, the
    // vhv fallback, aadx, aadz), drawn as Exercise days' (discreteSegments); "in range" a range arc (vhz)
    if (state === "tracking" || state === "analyzing")
        return { segments: [], tone: "", marker: -1, progress: -1, discrete: false, loading: true }
    if (state === "aboveRange")
        return { segments: [false, false, true], tone: "aboveRange", marker: -1, progress: -1, discrete: true }
    if (state === "belowRange")
        return { segments: [true, false, false], tone: "belowRange", marker: -1, progress: -1, discrete: true }
    if (state === "inRange") {
        var d = Number(view.devC), lo = Number(view.loC), hi = Number(view.hiC)
        if (!(hi > lo) || !(d >= lo) || !(d <= hi))
            return { segments: [false, true, false], tone: "", marker: -1, progress: -1, discrete: true }
        var at = Math.abs(d - lo) / Math.abs(hi - lo) * (1 / 3) + 1 / 3
        return { segments: [false, true, false], tone: "inRange", marker: Math.min(2 / 3, Math.max(1 / 3, at)),
                 progress: -1, discrete: false }
    }
    return { segments: [false, false, false], tone: "", marker: -1, progress: -1, discrete: true }
}

/* R22-C (R19-C rings): stock's goal arc on the Today cards (GoalArcUiModel D/vhw.java, drawn by D/twc.java:202 ->
   D/spu.java O() -> D/mxq.java cV(), cU()). The arc spans ARC_SWEEP degrees from ARC_START (mxq.cE(.., 0.17f): a gap of
   17 % of the circle at the bottom, 0 at three o'clock, clockwise), in a 44 dp box with an 8 dp stroke. Its progress is
   the value over the goal, not capped (vhw.c / vhw.b; 0 for a goal of 0). Drawn (cU's pqd/pqf/pqa/pqb):
     0              the whole arc in the track colour
     below 1        the progress from the start in the arc's colour; the rest of the arc in the track colour, with a
                    hole of the stroke and 3 dp each side round the progress's end (mxq.cG clips it out)
     1 exactly      the whole arc in the arc's colour
     above 1        the part past the last whole lap (progress % 1; a whole number: all of it) in the colour past the
                    goal (overGoalProgress, tertiaryDim) over the whole arc in the arc's colour, the same hole at its end
   and, from 1, a badge in the gap at the bottom (D/vdn.java, D/spu.java I()): "%dx" (0x7f140083) from 2 to under 10,
   else a check (attr 0x7f0401a6: gs_fitbit_check_small), in the arc's colour at 1 and the colour past the goal above.
   goalArc(progress, holeDeg) gives the parts: { lit: { from, sweep, tone } or null, rest: likewise or null, badge: ""
   "check" or "times", times, badgeTone }, tone "content" (the arc's colour), "track" or "over"; the sweeps here
   include the round caps (qml-asteroid ProgressArc's measure, as the range arcs: R19 PH-W3); holeDeg the gap seen
   between the progress's end and the rest (goalArcHole: stock's 3 dp on its 22 dp radius, the same angle on our
   smaller ring) */
var ARC_START = 120.6
var ARC_SWEEP = 298.8
function goalArcHole() {
    return (3 / 22) * 180 / Math.PI
}
function goalProgress(value, goal) {
    return goal > 0 ? Math.max(0, Number(value) || 0) / goal : 0
}
function goalArc(progress, holeDeg) {
    var p = Math.max(0, Number(progress) || 0)
    var out = { lit: null, rest: null, badge: "", times: 0, badgeTone: p > 1 ? "over" : "content" }
    if (p === 0) {
        out.rest = { from: ARC_START, sweep: ARC_SWEEP, tone: "track" }
        return out
    }
    var lap = p % 1
    if (lap === 0)
        lap = 1
    out.lit = { from: ARC_START, sweep: ARC_SWEEP * lap, tone: p > 1 ? "over" : "content" }
    if (lap < 1) {
        var from = ARC_START + ARC_SWEEP * lap + holeDeg
        var sweep = ARC_START + ARC_SWEEP - from
        if (sweep > 0)
            out.rest = { from: from, sweep: sweep, tone: p < 1 ? "track" : "content" }
    }
    if (p >= 1) {
        if (p >= 2 && p < 10) {
            out.badge = "times"
            out.times = Math.floor(p)
        } else {
            out.badge = "check"
        }
    }
    return out
}

/* R22-C: stock's score arc (ScoreArcUiModel D/via.java, D/vdu.java D() -> D/pqx.java, D/pqu.java): the goal arc's frame
   and hole, its progress capped at 1 (min(c / b, 1)), no badge. Cardio load without a target (D/xjy.java:145
   via(.., 1.0f, srg.n(load, maxCardioLoad))): the day's load over the maximum cardio load, capped, a maximum of 0 taken
   as 60 (D/srg.java:1445 n()); the maximum is the account's (Fitbit's servers), unknown here: stock's 60 */
var CARDIO_MAX_DEFAULT = 60
function cardioScoreProgress(load, maxLoad) {
    var max = maxLoad > 0 ? maxLoad : CARDIO_MAX_DEFAULT
    return Math.max(0, Math.min(1, (Number(load) || 0) / max))
}

/* R22-C (R19-C days): stock's discrete segmented arc (DiscreteSegmentedArcUiModel D/vhv.java, drawn by D/twc.java:157
   -> D/spu.java P() -> D/mxq.java cX()): the goal arc's frame (mxq.cF(.., 120.6f, 298.8f)), n segments with
   0.08433735 of the sweep between them, each lit (the arc's colour) or the track (primaryDim at 24 %), 8 dp; the
   arc's colour HIGHLIGHT (tertiaryDim) when every segment is lit, else DEFAULT (primaryDim), unless the card names
   one (vhv's constructor; the skin temp's ArcColor SKIN_TEMP_*); with every segment lit a check at the bottom (cX:
   attr 0x7f0401a6 in the arc's colour). discreteSegments(n, gapDeg): the segments' { from, sweep } (sweeps with
   their caps, as goalArc), gapDeg the space seen between two (stock's 0.08433735 of the sweep less its two round
   caps: discreteGap) */
var SEGMENT_SPACE = 0.08433735
// the space seen between two segments at stock's size: the path's space less a round cap at each end (4 dp on the 22 dp
// radius of the 44 dp box)
function discreteGap() {
    return SEGMENT_SPACE * ARC_SWEEP - 2 * (4 / 22) * 180 / Math.PI
}
function discreteSegments(n, gapDeg) {
    var out = []
    if (!(n > 0))
        return out
    var span = (ARC_SWEEP - (n - 1) * gapDeg) / n
    for (var i = 0; i < n; i++)
        out.push({ from: ARC_START + i * (span + gapDeg), sweep: span })
    return out
}
function allLit(segments) {
    if (!segments || segments.length === 0)
        return false
    for (var i = 0; i < segments.length; i++)
        if (!segments[i])
            return false
    return true
}

/* R22-C (R19-C days): the Exercise days card's segments (D/ync.java:257 i(), :85 s()): a lit segment for each day of
   the week with a workout, then an unlit one for each day still to the goal (none past the goal: more lit segments) */
function exerciseDaysSegments(done, goal) {
    var out = []
    for (var i = 0; i < done; i++)
        out.push(true)
    for (var k = done; k < goal; k++)
        out.push(false)
    return out
}

/* R19 PH-W3: the arc round the heart rate card's heart as stock draws it (D/ydl.java:631-664; HeartRateZoneConfig
   D/uib.java:68-87, the zone D/tzc.java:39-43, HeartRateZoneProgress D/uim.java a()). The zone of a reading by the
   heart rate reserve as sensorlogd counts it (metrics/healthMetrics.cpp zoneForBpm: Light below 40 %, Moderate from
   40 %, Vigorous from 60 %, Peak from 85 %), the segments lit up to that zone, and the reading's place on the arc:
   each zone a quarter, at its share of the zone's range (Light from resting, Peak up to the maximum).
   { zone: 0 Light .. 3 Peak, -1 without a reading; segments: 4 booleans; progress: 0..1 (0: stock draws no arc) } */
function heartZoneArc(bpm, restingHr, maxHr) {
    bpm = Number(bpm) || 0
    if (bpm <= 0)
        return { zone: -1, segments: [false, false, false, false], progress: 0 }
    var reserve = Math.max(1, maxHr - restingHr)
    var starts = [restingHr, restingHr + 0.40 * reserve, restingHr + 0.60 * reserve, restingHr + 0.85 * reserve]
    var fraction = (bpm - restingHr) / reserve
    var zone = fraction < 0.40 ? 0 : fraction < 0.60 ? 1 : fraction < 0.85 ? 2 : 3
    var from = starts[zone]
    var to = zone < 3 ? starts[zone + 1] : Math.max(maxHr, from + 1)
    var within = Math.min(1, Math.max(0, (Math.min(Math.max(bpm, restingHr), to) - from) / (to - from)))
    var segments = []
    for (var i = 0; i < 4; i++)
        segments.push(i <= zone)
    return { zone: zone, segments: segments, progress: (zone + within) / 4 }
}

/* R19 PH-W3: the chip of the heart rate card (TodayBadgeTypeUiModel HEART_RATE_ZONE_*, D/ydl.java:666-685); "" without
   a reading (stock's DEFAULT, and no subtitle to draw it on) */
var HEART_ZONE_BADGES = ["HEART_RATE_ZONE_LIGHT", "HEART_RATE_ZONE_MODERATE", "HEART_RATE_ZONE_VIGOROUS",
                         "HEART_RATE_ZONE_PEAK"]
function heartZoneBadge(zone) {
    return zone >= 0 && zone < 4 ? HEART_ZONE_BADGES[zone] : ""
}

/* R25-F (R19-C traces): the heart rate the Today card and the Heart rate page show: the day's latest reading, however
   old (0: none, "- -"). Stock's card and page read the same number (HeartRateCardViewModel and HeartRateDetailsViewModel
   through D/yqt.java:34 acma.g(uxq.a)), the newest passive heart rate stat of the day: D/urh.java:174-186 queries
   between the day's start and the next day's (D/uxc.java:201-219 i(), k()) with D/hdr.java:65 'SELECT * FROM
   PassiveStatEntity WHERE statId = ? AND endTime BETWEEN ? AND ? ORDER BY id DESC LIMIT 1', and the live readings
   replace it (D/egl.java:174, D/url.java:2130); D/ydl.java:600-604 draws "- -" only for 0. The 2 hours were the heart
   rate tile's (D/aapt.java:27 Duration.ofHours(2): its chart of the last 2 hours, 'No heart rate data has been collected
   in the last 2 hrs.' when that is empty, D/ega.java:842). day: HealthStats.heartRateDay() of the day shown. */
function heartRateShown(day) {
    return day && day.count > 0 && day.latest > 0 ? day.latest : 0
}

/* R25-F (R19-C traces): stock's Loading state of an arc (a score, discrete or range arc whose state is vdf "Loading";
   on the Today list the skin temp card while tracking or analyzing, D/acbf.java:593-594 aafz.d), as D/vdu.java d()
   draws it (:1103-1215): no ring, the icon in the arc's colour, and round it an endless comet, three animations of one
   1500 ms period (vf.v, infiniteRepeatable):
     turn  the whole, 270 -> 630 degrees, linear (tween 1500, CubicBezier(0, 0, 1, 1))
     head  0.01 -> 0.99 of a turn, CubicBezier(0.35, 0, 0.25, 1) over 1500 ms
     tail  0 -> 1 of a turn, CubicBezier(0.8, 0, 0.7, 0.5) over 1400 ms after 100 ms
   drawn (D/cry.java case 4) from the head to the tail: the box turned by turn + head + 11 degrees, the arc from -11
   degrees over (tail - head) turns, an 8 dp round-capped stroke on stock's 44 dp (ours: the size of our arcs), in a
   sweep gradient of the arc's colour from nothing at 0.3 of the turn to the full colour at its end (byi, stops 0.3
   and 1.0): the head nearly solid, fading out 241 degrees behind it.
   phase: 0..1 of the period. { turn, head, tail (turns), headAngle, from, sweep (degrees: 0 at three o'clock,
   clockwise, as ProgressArc), alpha(angle) } */
var LOADING_PERIOD_MS = 1500

/* y of a cubic Bezier easing (Compose's CubicBezierEasing(x1, y1, x2, y2), CSS's cubic-bezier) at x */
function cubicBezier(x1, y1, x2, y2, x) {
    if (!(x > 0))
        return 0
    if (x >= 1)
        return 1
    function at(p1, p2, t) {
        var u = 1 - t
        return 3 * u * u * t * p1 + 3 * u * t * t * p2 + t * t * t
    }
    var lo = 0, hi = 1
    for (var i = 0; i < 40; i++) {
        var mid = (lo + hi) / 2
        if (at(x1, x2, mid) < x)
            lo = mid
        else
            hi = mid
    }
    return at(y1, y2, (lo + hi) / 2)
}

function loadingArc(phase) {
    var p = (Number(phase) || 0) - Math.floor(Number(phase) || 0)
    var ms = p * LOADING_PERIOD_MS
    var turn = 270 + 360 * p
    var head = 0.01 + 0.98 * cubicBezier(0.35, 0, 0.25, 1, p)
    var tail = ms < 100 ? 0 : cubicBezier(0.8, 0, 0.7, 0.5, (ms - 100) / 1400)
    var headAngle = turn + 360 * head
    return {
        turn: turn, head: head, tail: tail, headAngle: headAngle,
        from: turn + 360 * Math.min(head, tail),
        sweep: 360 * Math.abs(head - tail)
    }
}

/* the comet's opacity at an angle (degrees, the arcs' frame) of a loadingArc(): stock's sweep gradient, which starts
   11 degrees past the head */
function loadingAlpha(arc, angle) {
    var f = (((angle - arc.headAngle - 11) % 360) + 360) % 360 / 360
    return f <= 0.3 ? 0 : (f - 0.3) / 0.7
}

/* the comet in n pieces along it, each { from, sweep, alpha } (alpha at the piece's middle) */
function loadingPieces(arc, n) {
    var out = []
    var step = arc.sweep / n
    for (var i = 0; i < n; i++) {
        var from = arc.from + i * step
        out.push({ from: from, sweep: step, alpha: loadingAlpha(arc, from + step / 2) })
    }
    return out
}

/* R19 PH-W2: the badge of a Today card (TodayBadgeTypeUiModel), which draws its subtitle as a chip in the badge's
   colours (D/aabm.java u(), D/loj.java:499-508: any badge, DEFAULT too; none: plain text). An activity card against
   its goal: GOAL_MET once the goal is reached, else DEFAULT (D/a.java:295-296 Y(), used by D/acbf.java:122 steps,
   D/ync.java:420 calories, D/xmi.java:84 distance, D/ync.java:158 floors, D/ydl.java:158 AZM) */
function goalBadge(value, goal) {
    return goal < 0 || value < goal ? "DEFAULT" : "GOAL_MET"
}

/* Hourly activity's: GOAL_MET once every hour of the day met its steps, else DEFAULT (D/acbf.java:624-641 p()) */
function hourlyBadge(hoursMet, hoursTotal) {
    return hourlyState(hoursMet, hoursTotal).state === "done" ? "GOAL_MET" : "DEFAULT"
}

/* the Sleep card's: the night's score band (D/aarf.java:67-82 f(): SLEEP_EXCELLENT, _GOOD, _FAIR, _POOR); without a
   night DEFAULT under "Goal: %1$s" (D/aarf.java:441); a night without a score band none */
function sleepBadge(night) {
    if (!night || !night.valid)
        return "DEFAULT"
    var bands = { "Excellent": "SLEEP_EXCELLENT", "Good": "SLEEP_GOOD", "Fair": "SLEEP_FAIR", "Poor": "SLEEP_POOR" }
    return bands[night.scoreLabel] || ""
}

/* R22-C (R19-C goalchip): the Sleep page's goal chip (SleepDetailsViewModel's "Sleep duration" card, D/zni.java:672-692):
   GOAL_MET once the night's time asleep reaches the goal ("Goal met" 0x7f140dbf), else SLEEP_GOAL_NOT_MET ("Goal not
   met" 0x7f140d01); SLEEP_GOAL_NOT_SET without a goal ("No goal set" 0x7f140cf8) */
function sleepGoalBadge(asleepMin, goalMin) {
    if (!(goalMin > 0))
        return "SLEEP_GOAL_NOT_SET"
    return (Number(asleepMin) || 0) >= goalMin ? "GOAL_MET" : "SLEEP_GOAL_NOT_MET"
}

/* Cardio load's: with a target, GOAL_MET while the day's load is inside it, else DEFAULT; none without a target
   (D/xjy.java:145) */
function cardioBadge(c) {
    if (!c || !c.hasTarget)
        return ""
    var load = c.load || 0
    return load >= c.low && load <= c.high ? "GOAL_MET" : "DEFAULT"
}

/* the week's nights with a value, and those in the range: { inRange, total } ("In range this week") */
function skinTempInRange(week) {
    var total = 0
    var inside = 0
    for (var i = 0; i < week.length; i++) {
        if (!week[i].hasVariation)
            continue
        total++
        if (week[i].state === "inRange")
            inside++
    }
    return { inRange: inside, total: total }
}

/* the week chart's axis: whole degrees either side of 0, at least 1, wide enough for the week's ranges and values */
function skinTempTicks(week, fahrenheit) {
    var m = 1
    for (var i = 0; i < week.length; i++) {
        var n = week[i]
        if (!n.hasVariation)
            continue
        var far = Math.max(Math.abs(skinTempDelta(n.devC, fahrenheit)), Math.abs(skinTempDelta(n.loC, fahrenheit)),
                           Math.abs(skinTempDelta(n.hiC, fahrenheit)))
        m = Math.max(m, Math.ceil(far))
    }
    return [-m, 0, m]
}

/* Kelvin as the weather app shows temperatures: whole degrees Celsius (or Fahrenheit) */
function temperature(kelvin, fahrenheit) {
    var c = kelvin - 273
    return fahrenheit ? Math.round(c * 9 / 5 + 32) : Math.round(c)
}
