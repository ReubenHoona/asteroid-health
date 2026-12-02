/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * Test double: Nemo.Mce's MceDisplay (the real one's State values, plugins.qmltypes); a test sets `state` to turn
 * the display off and on.
 */
import QtQuick

QtObject {
    enum State { DisplayOff, DisplayDim, DisplayOn }
    readonly property bool valid: true
    property int state: MceDisplay.DisplayOn
}
