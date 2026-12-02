/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

pragma Singleton

import QtQuick

/*
 * The colours of the Health screens of stock (Google Health / Fitbit on Wear OS, CP3A):
 * black pages and three category palettes of five tones each, and the greys of the charts.
 *
 *   FITNESS   steps, main goal, energy, distance, floors, Active Zone Minutes, hourly activity
 *   HEALTH    heart rate, resting heart rate
 *   WELLNESS  sleep, relax
 *
 * Stock: ColorPaletteCompat.java:44-58 (the 5 tones), vrh.java:48-92 and vrg.java:49-160 (which
 * category each metric uses), flex_lite_tile_{heartrate,primarygoal,sleep}_preview.xml (the tile
 * accents), health-fitness-20. The tones are [main, mid, dark, deep, light].
 */
QtObject {
    // the 5 tones of a category: main (icons, values, chart bars), mid, dark, deep, light
    readonly property var fitness: ({ main: "#43DCD0", mid: "#00867D", dark: "#00504B", deep: "#00201E", light: "#90F4EA" })
    readonly property var health: ({ main: "#2BC7F7", mid: "#0081A8", dark: "#004D68", deep: "#001F2D", light: "#BDE9FF" })
    readonly property var wellness: ({ main: "#D8B9FF", mid: "#8D62C5", dark: "#5A2F90", deep: "#290055", light: "#EDDCFF" })

    // the accent of the tiles (and complications) of the same metrics
    readonly property color tileFitness: "#80F7DD"
    readonly property color tileHealth: "#94D6FF"
    readonly property color tileWellness: "#E5C7FF"

    // chart track (the empty part of a ring or bar), chart labels, body text on black
    readonly property color track: "#2D3130"
    readonly property color label: "#BEC8C6"
    readonly property color text: "#DADCE0"

    // the palette of a category by name ("fitness", "health", "wellness")
    function category(name) {
        return name === "health" ? health : name === "wellness" ? wellness : fitness
    }

    // R19 PH-W3: stock's protected colours (their names: ProtectedColors, D/vri.java toString; the values: D/usn.java:287
    // from D/vrh.java and D/vrg.java). The heart rate zones Light, Moderate, Vigorous, Peak: the zone arc (ArcColor
    // HEART_RATE_ZONE_*, D/vdu.java:794-) and the zone chip's background (D/aaog.java:1601 e()); zoneTexts: the chip's
    // text, stock's onHeartRateZone* (:1715 f(); not named "on...": QML takes such a name for a signal handler)
    readonly property var zones: ["#2BC7F7", "#54D071", "#FFBA2B", "#E46962"]
    readonly property var zoneTexts: ["#001F2D", "#002110", "#271900", "#410E0B"]
    // the night's skin temperature against the personal range (ArcColor SKIN_TEMP_BELOW, _IN_RANGE, _ABOVE)
    readonly property color skinTempBelow: "#90BAFF"
    readonly property color skinTempInRange: "#54D071"
    readonly property color skinTempAbove: "#FFBA2B"
    // the marker of a range arc (D/pqs.java b(): white)
    readonly property color rangeMarker: "#FFFFFF"
    // R19 PH-W6: the classic sleep levels' dots (IconColor SLEEP_STAGE_AWAKE, _RESTLESS, _ASLEEP: D/twd.java:211-223,
    // ProtectedColors sleepStageAwake, sleepStageRestless, sleepStageAsleep)
    readonly property color sleepAwake: "#FF9BBB"
    readonly property color sleepRestless: "#FFBA2B"
    readonly property color sleepAsleep: "#D8B9FF"
    // R22-C (R19-C colours): the stages' dots (IconColor SLEEP_STAGE_REM, _LIGHT, _DEEP: D/aahx.java:175-184,
    // D/twd.java:196-213 -> ProtectedColors sleepStageRem (the scheme's onSurface), sleepStageLight, sleepStageDeep:
    // D/vri.java, D/usn.java:287); Awake is sleepAwake
    readonly property color sleepRem: "#EBF1FF"
    readonly property color sleepLight: "#90BAFF"
    readonly property color sleepDeep: "#8D62C5"

    // R22-C: the Today cards' goal, score and discrete arcs and the icon inside them (D/twc.java E(): GOAL_ARC D/spu.java
    // O(), SCORE_ARC D/vdu.java D(), DISCRETE_SEGMENTED_ARC D/spu.java P(); ArcColor DEFAULT and HIGHLIGHT D/vdu.java
    // W()) take the Fitbit app's own colour scheme (D/abjc.java:20 from D/abjb.java, D/abjd.java), not the categories':
    // the arc and its icon primaryDim, the track primaryDim at 24 % (bxb.h(primaryDim, 0.24f), D/twc.java:157, :202,
    // :210), past the goal and a discrete arc with every segment lit (HIGHLIGHT) tertiaryDim
    readonly property color goalArc: "#A8C7FA"
    readonly property color goalArcTrack: "#3DA8C7FA"
    readonly property color goalArcOver: "#6DD58C"

    // the colour of a skin temperature arc by HealthFormat.skinTempArc's tone ("": stock's DEFAULT, primaryDim)
    function skinTemp(tone) {
        return tone === "inRange" ? skinTempInRange : tone === "aboveRange" ? skinTempAbove
             : tone === "belowRange" ? skinTempBelow : goalArc
    }

    // R19 PH-W2: the other chips of the Today cards (D/aaog.java:1601 e() the background, :1715 f() the text).
    // DEFAULT and GOAL_MET take the Fitbit app's own colour scheme (D/abjc.java:20 frl from D/abjb.java and
    // D/abjd.java, without the system's dynamic colours): DEFAULT its secondaryDim and onSecondary, GOAL_MET its
    // tertiaryDim and onTertiary; the sleep bands stock's protected sleepScore* colours (D/vri.java, D/usn.java:287);
    // SLEEP_GOAL_NOT_MET the Fair ones and SLEEP_GOAL_NOT_SET the Poor ones, as stock
    readonly property var badges: ({
        "DEFAULT": { bg: "#7FCFFF", fg: "#001D35" },
        "GOAL_MET": { bg: "#6DD58C", fg: "#072711" },
        "SLEEP_EXCELLENT": { bg: "#54D071", fg: "#002110" },
        "SLEEP_GOOD": { bg: "#90BAFF", fg: "#001944" },
        "SLEEP_FAIR": { bg: "#FFBA2B", fg: "#271900" },
        "SLEEP_POOR": { bg: "#FF8B5B", fg: "#380C00" },
        "SLEEP_GOAL_NOT_MET": { bg: "#FFBA2B", fg: "#271900" },
        "SLEEP_GOAL_NOT_SET": { bg: "#FF8B5B", fg: "#380C00" }
    })

    // a Today card's chip by stock's badge type (TodayBadgeTypeUiModel; D/aaog.java:1601 e() the background, :1715 f()
    // the text): { bg, fg }, or null for none ("": the subtitle is plain text)
    function badge(type) {
        var z = ["HEART_RATE_ZONE_LIGHT", "HEART_RATE_ZONE_MODERATE", "HEART_RATE_ZONE_VIGOROUS",
                 "HEART_RATE_ZONE_PEAK"].indexOf(type)
        if (z >= 0)
            return { bg: zones[z], fg: zoneTexts[z] }
        return badges[type] || null
    }
}
