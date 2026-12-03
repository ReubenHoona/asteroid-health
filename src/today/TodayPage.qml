/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import QtQuick
import org.asteroid.controls

import "../data"
import "../data/HealthFormat.js" as Format
import "../theme"
import "../ui"

/*
 * The Health app's first screen as stock's Today list (TodayRoute, health-fitness-02): a scrolling
 * list (a ScalingList: the TransformingLazyColumn's edge scaling) with the main goal ring (its type the phone's: steps,
 * energy, distance, floors or Active Zone Minutes, R5 E-18; a tap opens that metric's page), then one
 * card per metric in stock's order: Steps, Energy burned, Distance, Floors, Active Zone Minutes,
 * Exercise days (stock's stat 6, EXERCISE: uxo.java; M4 WO-10), Hourly activity, Heart rate, Resting
 * heart rate, Sleep, Skin temp variation (stock's stat 14, SKIN_TEMP, HEALTH: uxx.java; M4 WO-13), Cardio load (R5
 * E-09: the day's load and its target, CardioLoadCardViewModel). No title (the
 * curved time of the app sits at the top as in the other apps). A tap on a card says which one it is: opened(key).
 * Last, once a phone ended a sync here, stock's sync section (SyncRow, R5 E-08); the list's opening asks for a
 * sync (stock WEAR_TODAY_APP_OPEN, mri.java:207-211).
 */
Item {
    id: page

    // set by the LayerStack
    property int depth
    property var pop

    signal opened(string key)

    // the rows: rebuilt whenever the data changed (HealthData.version)
    readonly property var rows: build(HealthData.version)
    readonly property alias list: list

    // a card's row; R19 PH-W3: `arc` (optional) gives a range arc instead of the ring: { segments, segmentColor, marker,
    // iconColor, badge } (MetricCard's); R22-C: `discrete` makes the segments stock's discrete segmented arc, `scoreArc`
    // the ring a score arc (capped, no badge). A goal or score arc's icon is the arc's colour (stock draws the icon
    // inside the arc, in its colour: D/mxq.java cU() bbm.a(.., d), cX(); HealthPalette.goalArc). R25-F: `loading` the arc
    // in stock's Loading state (MetricCard.loading)
    function card(key, title, icon, category, value, unit, subtitle, textValue, progress, arc) {
        var tones = HealthPalette.category(category)
        arc = arc || {}
        progress = progress === undefined ? -1 : progress
        return { type: "card", key: key, title: title, icon: icon, category: category, value: value,
                 unit: unit, subtitle: subtitle, textValue: textValue === true,
                 progress: progress,
                 segments: arc.segments || [], segmentColor: arc.segmentColor || tones.main,
                 marker: arc.marker === undefined ? -1 : arc.marker,
                 iconColor: arc.iconColor || (progress >= 0 ? HealthPalette.goalArc : tones.main),
                 badge: arc.badge || "", discrete: arc.discrete === true, scoreArc: arc.scoreArc === true,
                 loading: arc.loading === true }
    }

    function build(version) {
        var t = HealthData.today
        var s = HealthData.summary(t)
        var steps = HealthData.stepsOf(t)
        var main = HealthData.mainGoal()
        var goalValue = Format.goalValue(main.type, s, steps)
        var hr = HealthData.heartDay(t)
        var resting = HealthData.restingOf(t)
        var night = HealthData.sleep()
        var skin = HealthData.skinTemp(t)
        var out = []

        //% "Steps"
        var tSteps = qsTrId("id-steps")
        //% "Energy burned"
        var tEnergy = qsTrId("id-energy-burned")
        //% "Cal"
        var uCal = qsTrId("id-unit-cal")
        //% "Distance"
        var tDistance = qsTrId("id-distance")
        //% "Floors"
        var tFloors = qsTrId("id-floors")
        //% "Active Zone Minutes"
        var tAzm = qsTrId("id-azm")
        // R22-C (R19-C days): stock's Exercise days card (D/ync.java:253-258 i()): "Exercise" (0x7f140dee), its value
        // "%1$d of %2$d" (0x7f140dda), "Days this week" (0x7f140db5) under it: the texts of the Exercise days page
        // (ExerciseDaysPage.qml: id-exercise, id-days-of, id-days-this-week)
        //% "Exercise"
        var tExercise = qsTrId("id-exercise")
        //% "%1 of %2"
        //: %1 is the days of this week with a workout, %2 the goal (3)
        var vExercise = qsTrId("id-days-of")
        //% "Days this week"
        var sExercise = qsTrId("id-days-this-week")
        //% "Hourly activity"
        var tHourly = qsTrId("id-hourly-activity")
        //% "Heart rate"
        var tHeart = qsTrId("id-heart-rate")
        //% "bpm"
        var uBpm = qsTrId("id-bpm")
        //% "Resting heart rate"
        var tResting = qsTrId("id-resting-heart-rate")
        //% "Sleep"
        var tSleep = qsTrId("id-sleep")
        //% "No data yet"
        var sNoData = qsTrId("id-no-data-yet")
        //% "Skin temp variation"
        var tSkin = qsTrId("id-skin-temp-variation")
        //% "Last sleep session"
        var sLastSleep = qsTrId("id-last-sleep-session")

        out.push({ type: "goal", key: Format.goalCardKey(main.type), caption: HealthText.goalCaption(main.type),
                   value: HealthText.goalValueText(main.type, goalValue), icon: Format.goalIcon(main.type),
                   subtitle: HealthText.goalText(goalValue, main.target, main.type),
                   fraction: Format.goalFraction(goalValue, main.target) })
        // stock's Morning Brief card (MorningBriefCardViewModel, R5 E-10): in the morning, under the ring; it opens
        // the brief
        if (Format.morningCardShown(t)) {
            //% "Morning Brief"
            var tBrief = qsTrId("id-morning-brief")
            //% "Start your day"
            out.push(card("morning", tBrief, "ios-sunny", "wellness", qsTrId("id-start-your-day"), "", "", true))
        }
        // stock's activity cards (R17 PH-W1): a ring of the day's value against the metric's own goal round the icon
        // (vhw: D/acbf.java:122 steps, D/ync.java:420 calories, D/xmi.java:84 distance, D/ync.java:158 floors,
        // D/ydl.java:158 AZM) and "N left", "Goal met" or "N over goal" under the value (D/aflu.java:384-397); R19 PH-W2:
        // that line as stock's chip, GOAL_MET once the goal is reached, else DEFAULT (Format.goalBadge). R22-C: the ring
        // is stock's goal arc (Format.goalArc), its progress not capped (laps past the goal). PH-W5: the AZM card's goal
        // is the daily one (AzmCardViewModel takes tfe.a: D/tfe.java:350 xqm with DailyActivityGoals.azm, D/tew.java
        // case 3, D/tev.java:234 tub.e; the weekly WeeklyActivityGoalsEntity.activeZoneMinutes is tfe.c, the page's)
        function activity(key, title, icon, value, unit, amount, type) {
            var goal = HealthData.goalOf(type)
            return card(key, title, icon, "fitness", value, unit, HealthText.goalText(amount, goal, type), false,
                        Format.goalProgress(amount, goal), { badge: Format.goalBadge(amount, goal) })
        }
        var kcal = Format.energyValue(s.energyKcal)
        var dist = Format.distance(s.distanceM, HealthText.imperial)
        out.push(activity("steps", tSteps, "eos-health-steps", HealthText.number(steps), "", steps, "steps"))
        out.push(activity("energy", tEnergy, "eos-health-energy", HealthText.number(kcal), uCal, kcal, "calories"))
        out.push(activity("distance", tDistance, "eos-health-distance", dist.value.toLocaleString(Qt.locale(), "f", 2),
                          dist.unit, Math.max(0, s.distanceM || 0), "distance"))
        out.push(activity("floors", tFloors, "eos-health-floors", HealthText.number(s.floors || 0), "", s.floors || 0,
                          "floors"))
        out.push(activity("azm", tAzm, "eos-health-azm", HealthText.number(s.azm || 0), "", s.azm || 0, "azm"))
        var week = Format.exerciseWeek(HealthData.weekWorkouts(t), Format.weekStartMs(t.getTime()))
        // R22-C (R19-C days): round the icon stock's discrete segmented arc of the week (vhv, D/ync.java:257 with s():
        // a lit segment per day with a workout, an unlit one per day still to the goal), HIGHLIGHT once all are lit
        var exSegments = Format.exerciseDaysSegments(week.done, Format.EXERCISE_DAYS_GOAL)
        var exColour = Format.allLit(exSegments) ? HealthPalette.goalArcOver : HealthPalette.goalArc
        out.push(card("exercise", tExercise, "eos-exercise", "fitness",
                      vExercise.arg(HealthText.number(week.done)).arg(HealthText.number(Format.EXERCISE_DAYS_GOAL)), "",
                      sExercise, false, -1,
                      { segments: exSegments, segmentColor: exColour, iconColor: exColour, discrete: true }))
        // R19 PH-W2: its line as a chip, GOAL_MET once every hour met (D/acbf.java:624-641)
        out.push(card("hourly", tHourly, "eos-health-hourly", "fitness", String(s.hoursMet || 0), "",
                      HealthText.hourlyText(s.hoursMet || 0, s.hoursTotal || 0), false, -1,
                      { badge: Format.hourlyBadge(s.hoursMet || 0, s.hoursTotal || 0) }))

        // the day's latest reading, however old (R25-F, R19-C traces: stock's card shows the newest heart rate of the
        // day, Format.heartRateShown; the 2 hours were the heart rate tile's). R19 PH-W3, stock's card
        // (D/ydl.java:600-685): with a reading the zone's chip (Light, Moderate, Vigorous or Peak) and 4 segments round
        // the heart lit up to the zone in its colour, the reading's place on them and the heart in that colour (no arc
        // while the reading is at or below resting: stock's progress 0); without one "- -" and nothing under it (the
        // decompiled branches read inverted: the "- -" / "no value" one is the bpm 0 one)
        var bpm = Format.heartRateShown(hr)
        var fresh = bpm > 0
        var zone = Format.heartZoneArc(bpm, HealthData.metrics.restingHr(), HealthData.metrics.maxHr())
        var zoneArc = { badge: Format.heartZoneBadge(zone.zone) }
        if (zone.progress > 0) {
            zoneArc.segments = zone.segments
            zoneArc.segmentColor = HealthPalette.zones[zone.zone]
            zoneArc.iconColor = HealthPalette.zones[zone.zone]
            zoneArc.marker = zone.progress
        }
        out.push(card("heartrate", tHeart, "eos-health-heart", "health",
                      fresh ? String(bpm) : HealthText.none, uBpm,
                      fresh ? HealthText.zoneName(zone.zone) : "", false, -1, zoneArc))
        out.push(card("resting", tResting, "eos-health-resting", "health",
                      resting > 0 ? String(resting) : HealthText.none, uBpm, ""))
        // stock's Sleep card (aarf.java g(), c()): with a night, the time asleep and its score, a ring of the time
        // asleep against the sleep goal round the icon; without one "No data yet" and "Goal: %1$s" (R5 E-22). R19 PH-W2:
        // the score as a chip in its band's colours, "Goal: %1$s" in DEFAULT's (Format.sleepBadge)
        var sleepGoal = HealthData.sleepGoalOf(night)
        out.push(card("sleep", tSleep, "eos-health-sleep", "wellness",
                      night.valid ? HealthText.durationText(night.main.asleepMin) : sNoData, "",
                      night.valid ? (night.scoreLabel || "") : HealthText.sleepGoalText(sleepGoal), true,
                      night.valid ? Format.goalProgress(night.main.asleepMin, sleepGoal) : -1,
                      { badge: Format.sleepBadge(night) }))
        // stock's card (acbf.java o(), aanu.java): the morning's variation against the personal range as a word,
        // "Last sleep session" under it; the thermometer with an arrow up above the range, down below it. R19 PH-W3:
        // round it stock's three-segment arc (Format.skinTempArc): in range the middle lit green with the night's place
        // on it (the thermometer green too), above or below the last or the first segment lit. R22-C: those and the
        // states without a night's value are stock's discrete arcs (vhv), tracking and analyzing its score arc in the
        // Loading state (aafz.d; R25-F: drawn as stock draws it, MetricCard.loading); the thermometer in the arc's colour
        // (R19-C traces: the icon is drawn inside the arc, in its colour)
        var skinArc = Format.skinTempArc(skin)
        var skinColour = HealthPalette.skinTemp(skinArc.tone)
        out.push(card("skintemp", tSkin, Format.skinTempIcon(skin.state), "health", HealthText.skinTempStateText(skin),
                      "", Format.skinTempHasValue(skin.state) ? sLastSleep : "", true, skinArc.progress,
                      { segments: skinArc.segments, segmentColor: skinColour, marker: skinArc.marker,
                        iconColor: skinColour, discrete: skinArc.discrete, scoreArc: skinArc.progress >= 0,
                        loading: skinArc.loading === true }))
        // stock's Cardio load card: the day's load, the target under it (R5 E-09); with a target a ring round the icon
        // towards the top of the target (D/xjy.java:203, R17 PH-W1). R19 PH-W2: with a target the target as a chip,
        // GOAL_MET while the load is inside it (Format.cardioBadge). R22-C (R17-health L5): without a target stock's
        // score arc of the load over the maximum load (D/xjy.java:145 via(.., 1.0f, srg.n(load, max)):
        // Format.cardioScoreProgress), both capped at 1 with no badge
        var cardio = HealthData.cardioLoad(t)
        var cardioTarget = cardio.hasTarget && cardio.high > 0
        //% "Cardio load"
        var tCardio = qsTrId("id-cardio-load")
        out.push(card("cardioload", tCardio, "ms-monitor_heart", "fitness", HealthText.number(cardio.load || 0), "",
                      HealthText.cardioTargetText(cardio), false,
                      cardioTarget ? Math.min(1, Format.goalProgress(cardio.load || 0, cardio.high))
                                   : Format.cardioScoreProgress(cardio.load || 0, 0),
                      { badge: Format.cardioBadge(cardio), scoreArc: true }))
        out.push({ type: "settings", key: "settings" })
        if (syncRow.shown)
            out.push({ type: "sync", key: "sync" })
        return out
    }

    // the sync section's state, kept here so that the list's row and the opening's request read one place
    SyncRow { id: syncRow; visible: false; width: 0 }
    Component.onCompleted: if (syncRow.shown) syncRow.ask("today")

    ScalingList {
        id: list
        objectName: "todayList"
        anchors.fill: parent
        model: page.rows
        itemDelegate: Item {
            id: row
            property var modelData
            property int index
            height: inner.height

            // the row is as wide as the list's and as tall as its card: the card's own height
            Loader {
                id: inner
                width: row.width
                sourceComponent: !row.modelData ? null : row.modelData.type === "goal" ? goalComponent :
                                 row.modelData.type === "settings" ? settingsComponent :
                                 row.modelData.type === "sync" ? syncComponent : cardComponent
            }
            Component {
                id: syncComponent
                SyncRow {
                    objectName: "syncRow"
                    width: row.width
                }
            }
            Component {
                id: settingsComponent
                Button {
                    objectName: "settingsRow"
                    variant: "tonal"
                    iconName: "ios-settings-outline"
                    //% "Settings"
                    text: qsTrId("id-settings")
                    onClicked: page.opened("settings")
                }
            }
            Component {
                id: goalComponent
                GoalCard {
                    objectName: "goalCard"
                    value: row.modelData.value
                    caption: row.modelData.caption
                    subtitle: row.modelData.subtitle
                    fraction: row.modelData.fraction
                    iconName: row.modelData.icon
                    onClicked: page.opened(row.modelData.key)
                }
            }
            Component {
                id: cardComponent
                MetricCard {
                    objectName: "card-" + row.modelData.key
                    title: row.modelData.title
                    iconName: row.modelData.icon
                    category: row.modelData.category
                    value: row.modelData.value
                    unit: row.modelData.unit
                    subtitle: row.modelData.subtitle
                    textValue: row.modelData.textValue
                    progress: row.modelData.progress
                    segments: row.modelData.segments
                    segmentColor: row.modelData.segmentColor
                    marker: row.modelData.marker
                    iconColor: row.modelData.iconColor
                    badge: row.modelData.badge
                    discrete: row.modelData.discrete
                    scoreArc: row.modelData.scoreArc
                    loading: row.modelData.loading === true
                    onClicked: page.opened(row.modelData.key)
                }
            }
        }
    }
}
