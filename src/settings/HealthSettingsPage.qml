/*
 * Copyright (C) 2026 eos-mainline contributors
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

import QtQuick
import Nemo.Configuration
import org.asteroid.controls

import "../data"
import "../ui"

// The Health app's settings, one list that applies a change at once (no Save button, health-fitness-24):
// 'Daily step goal' (the one goal the tile, the complications and the celebration share), 'Reminders to
// move', 'High heart rate' and 'Low heart rate'. The daemon reads a change as soon as it is made
// (LoggerSettings.healthSettingsChanged). Stock has no logging
// switches and no developer rows here: the logger keeps its own settings (LoggerSettings).
// R8 E-29: stock's watch has no rows of its own for the reminders and the heart rate thresholds (Today's
// settings have only Sign out, SettingsDetailsViewModel.java:34-39): the phone app owns them. Once the phone
// has sent them (asteroid-btsyncd's <prof> <rm>/<hh> groups set /org/asteroidos/health/settings-from-phone),
// the three rows are left out, as stock; the goal row stays (the phone's goal wins at its next change, the
// WO-11 rule). Without a phone that sends them the rows stay, so they can still be set.
HealthPage {
    id: page
    //% "Settings"
    title: qsTrId("id-settings")

    // a page the list asks for: "goal" (the step goal)
    signal pageRequested(string name)

    readonly property var settings: HealthData.settings

    // the phone sent the reminders or the heart rate thresholds (asteroid-btsyncd healthprofile.h)
    readonly property bool fromPhone: fromPhoneKey.value === true || String(fromPhoneKey.value) === "true"
    ConfigurationValue {
        id: fromPhoneKey
        key: "/org/asteroidos/health/settings-from-phone"
        defaultValue: false
    }

    // the heart rate thresholds in force: the setting, or (0, automatic) the default for the profile
    function highBpm() {
        return settings.hrAlertHighBpm > 0 ? settings.hrAlertHighBpm : HealthData.metrics.defaultHighBpm()
    }
    function lowBpm() {
        return settings.hrAlertLowBpm > 0 ? settings.hrAlertLowBpm : HealthData.metrics.defaultLowBpm()
    }

    Button {
        objectName: "goalRow"
        width: page.contentWidth
        variant: "tonal"
        iconName: "eos-health-steps"
        //% "Daily step goal"
        text: qsTrId("id-daily-step-goal")
        secondaryText: HealthText.number(HealthData.stepGoal)
        onClicked: page.pageRequested("goal")
    }
    SwitchButton {
        objectName: "remindersRow"
        visible: !page.fromPhone
        width: page.contentWidth
        //% "Reminders to move"
        text: qsTrId("id-reminders-to-move")
        secondaryText: checked ?
            //% "On"
            qsTrId("id-on") :
            //% "Off"
            qsTrId("id-off")
        checked: page.settings.remindersEnabled
        onToggled: (value) => page.settings.remindersEnabled = value
    }
    SwitchButton {
        objectName: "highRow"
        visible: !page.fromPhone
        width: page.contentWidth
        //% "High heart rate"
        text: qsTrId("id-high-heart-rate")
        //% "%1 bpm"
        //: %1 is a heart rate
        secondaryText: qsTrId("id-bpm-value").arg(page.highBpm())
        checked: page.settings.hrAlertHighEnabled
        onToggled: (value) => page.settings.hrAlertHighEnabled = value
    }
    SwitchButton {
        objectName: "lowRow"
        visible: !page.fromPhone
        width: page.contentWidth
        //% "Low heart rate"
        text: qsTrId("id-low-heart-rate")
        secondaryText: qsTrId("id-bpm-value").arg(page.lowBpm())
        checked: page.settings.hrAlertLowEnabled
        onToggled: (value) => page.settings.hrAlertLowEnabled = value
    }
}
