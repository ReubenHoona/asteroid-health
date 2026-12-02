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

// Last night's sleep (the Sleep card's page, health-fitness-02 and -17): the time asleep, the score,
// bedtime and wake-up time in the user's 12 or 24 hour format, the stages (Awake, REM, Light, Deep: minutes
// and share of the night) and the naps. From the night sensorlogd estimated from steps and heart rate
// (SleepDataLoader.lastNight). Without one: 'No data yet'. Under either the sleep goal, 'Goal: %1$s' (R5 E-22: the
// page's head is stock's Sleep card, SleepDetailsViewModel.java:113 aahx.c, aarf.java:441). WELLNESS colours.
// R19 PH-W6: a night without stages (sensorlogd: under 3 hours asleep, or too few heart rate readings) shows stock's
// classic levels instead: 'Tracked sleep' (D/aaia.java:78, 0x7f140cff) over Awake, Restless and Asleep
// (ClassicSleepLevel, D/aahx.java:97-150): the spells and minutes of Awake and Restless ("2 times for 12 min",
// plurals 0x7f12011c), the minutes of Asleep, each with its dot in stock's level colour (IconColor SLEEP_STAGE_*)
HealthPage {
    id: page
    readonly property var tones: HealthPalette.wellness
    // the night shown (a test may give another)
    property var night: { HealthData.version; return HealthData.sleep() }
    readonly property bool valid: night.valid === true
    readonly property var main: night.main || ({})
    readonly property bool classic: main.levels === "classic"

    //% "Sleep"
    title: qsTrId("id-sleep")

    // stock's classic row: "N time(s) for <duration>" with the spells, else the duration alone
    function spellsText(count, minutes) {
        if (count === 1)
            //% "%1 time for %2"
            //: %1 is 1 (a spell of the sleep level), %2 its minutes in all (stock plurals 0x7f12011c, one)
            return qsTrId("id-sleep-level-time").arg(count).arg(HealthText.durationText(minutes))
        if (count > 1)
            //% "%1 times for %2"
            //: %1 is the spells of the sleep level (2 or more), %2 their minutes in all (stock plurals 0x7f12011c)
            return qsTrId("id-sleep-level-times").arg(count).arg(HealthText.durationText(minutes))
        return HealthText.durationText(minutes)
    }

    function levels() {
        return [
            //% "Awake"
            { name: qsTrId("id-sleep-awake"), value: spellsText(main.awakeCount || 0, main.awakeMin || 0),
              color: HealthPalette.sleepAwake },
            //% "Restless"
            { name: qsTrId("id-sleep-restless"), value: spellsText(main.restlessCount || 0, main.restlessMin || 0),
              color: HealthPalette.sleepRestless },
            //% "Asleep"
            { name: qsTrId("id-sleep-asleep"), value: HealthText.durationText(main.levelAsleepMin || 0),
              color: HealthPalette.sleepAsleep }
        ]
    }

    // R22-C (R19-C colours): each stage's dot and line in stock's colour (IconColor SLEEP_STAGE_*: D/aahx.java:175-184;
    // HealthPalette.sleepAwake, sleepRem, sleepLight, sleepDeep), not the WELLNESS tones
    function stages() {
        if (classic)
            return levels()
        return [
            //% "Awake"
            { name: qsTrId("id-sleep-awake"), minutes: main.awakeMin || 0, pct: main.awakePct || 0, color: HealthPalette.sleepAwake },
            //% "REM sleep"
            { name: qsTrId("id-sleep-rem"), minutes: main.remMin || 0, pct: main.remPct || 0, color: HealthPalette.sleepRem },
            //% "Light sleep"
            { name: qsTrId("id-sleep-light"), minutes: main.lightMin || 0, pct: main.lightPct || 0, color: HealthPalette.sleepLight },
            //% "Deep sleep"
            { name: qsTrId("id-sleep-deep"), minutes: main.deepMin || 0, pct: main.deepPct || 0, color: HealthPalette.sleepDeep }
        ]
    }

    StatBlock {
        objectName: "sleepDuration"
        caption: page.valid ?
            //% "Last night's sleep"
            qsTrId("id-last-night-sleep") : ""
        value: page.valid ? HealthText.durationText(page.main.asleepMin) : HealthText.none
        valueRole: page.valid ? "titleLarge" : "numeralSmall"
        valueColor: page.tones.main
        note: page.valid ? (page.night.scoreLabel || "") :
            //% "No data yet"
            qsTrId("id-no-data-yet")
        // R22-C (R19-C goalchip): with a night stock's goal chip under it, "Goal met" or "Goal not met" in its badge's
        // colours (SleepDetailsViewModel's "Sleep duration" card: D/zni.java:672-692, the time asleep against the goal);
        // without one the goal it would be held against (R5 E-22: "Goal: %1$s", D/aarf.java:441)
        badge: page.valid ? Format.sleepGoalBadge(page.main.asleepMin, HealthData.sleepGoalOf(page.night)) : ""
        badgeText: page.valid ? HealthText.sleepGoalChipText(badge) : ""
        noteBottom: page.valid ? "" : HealthText.sleepGoalText(HealthData.sleepGoalOf(page.night))
    }

    // bedtime and wake-up time, in the user's 12 or 24 hour format (health-fitness-13)
    StatBlock {
        objectName: "sleepBedtime"
        visible: page.valid
        //% "Bedtime"
        caption: qsTrId("id-bedtime")
        value: page.valid ? TimeFormat.time(new Date(page.main.startMs)) : ""
        valueRole: "titleLarge"
        valueColor: page.tones.main
    }
    StatBlock {
        objectName: "sleepWake"
        visible: page.valid
        //% "Wake up"
        caption: qsTrId("id-wake-up")
        value: page.valid ? TimeFormat.time(new Date(page.main.endMs)) : ""
        valueRole: "titleLarge"
        valueColor: page.tones.main
    }

    SectionLabel {
        objectName: "sleepLevelsLabel"
        visible: page.valid
        text: page.classic ?
            //% "Tracked sleep"
            qsTrId("id-tracked-sleep") :
            //% "Sleep stages"
            qsTrId("id-sleep-stages")
    }
    Repeater {
        model: page.valid ? page.stages() : []
        delegate: Item {
            objectName: "stage" + index
            width: page.contentWidth
            height: stageColumn.height + Theme.dp(8)
            Rectangle {
                id: swatch
                objectName: "stageDot" + index
                width: Theme.dp(10)
                height: width
                radius: width / 2
                color: modelData.color
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Theme.dp(10)
            }
            // the stage and, under it, its minutes and its share of the night
            Column {
                id: stageColumn
                anchors {
                    left: swatch.right
                    leftMargin: Theme.dp(8)
                    right: parent.right
                    verticalCenter: parent.verticalCenter
                }
                Label {
                    width: parent.width
                    text: modelData.name
                    role: "labelMedium"
                    color: Theme.color.onSurface
                }
                Label {
                    objectName: "stageValue" + index
                    width: parent.width
                    text: modelData.value !== undefined ? modelData.value
                                                        : HealthText.durationText(modelData.minutes) + " · " + modelData.pct + "%"
                    role: "bodySmall"
                    color: modelData.color
                    font.features: Theme.tabularNumerals
                }
            }
        }
    }

    StatBlock {
        objectName: "sleepNaps"
        visible: page.valid && (page.night.napMin || 0) > 0
        //% "Naps"
        caption: qsTrId("id-sleep-naps")
        value: HealthText.durationText(page.night.napMin || 0)
        valueColor: page.tones.main
    }
}
