/*
 * Copyright (C) 2026 eos
 * SPDX-License-Identifier: GPL-3.0-or-later
 *
 * The real main.qml on the fixtures of make-fixtures.py, 384x384 (a round screen): the Today list of
 * metric cards, every detail page, the settings, the open request of the launcher's tiles and the
 * Morning Brief; a screenshot of each screen in /tmp/w3hlth-shots (with the round edge drawn in) and,
 * on every screen, a check that no text is cut off by the round edge or drawn over other text.
 * Every number the gaps' changes name (stock's colours, sizes, wording, order) is an assertion.
 */

import QtQuick
import QtTest
import Nemo.Configuration
import Nemo.Mce
import org.asteroid.controls

import "../src/data"
import "../src/data/HealthStats.js" as Stats
import "../src/data/HealthFormat.js" as Format
import "../src/theme"

Item {
    width: 384
    height: 384

    Rectangle { anchors.fill: parent; color: "black" }

    Item {
        id: screen
        width: 384
        height: 384
        clip: true
        Item { id: host; anchors.fill: parent }
        // the round display: what is outside it is never seen
        Canvas {
            anchors.fill: parent
            z: 100
            onPaint: {
                var ctx = getContext("2d")
                ctx.fillStyle = "#000000"
                ctx.beginPath()
                ctx.rect(0, 0, width, height)
                ctx.arc(width / 2, height / 2, width / 2, 0, 2 * Math.PI, true)
                ctx.fill()
                ctx.strokeStyle = "#555555"
                ctx.lineWidth = 1
                ctx.beginPath()
                ctx.arc(width / 2, height / 2, width / 2 - 0.5, 0, 2 * Math.PI)
                ctx.stroke()
            }
        }
    }

    // R19 PH-W3: cards made alone by a test, off the screen (never in the screen's text checks)
    Item { id: bench; x: 400; width: 384; height: 384 }

    ConfigurationValue { id: goalKey; key: "/org/asteroidos/ux/steps-goal"; defaultValue: 10000 }
    ConfigurationValue { id: use12h; key: "/org/asteroidos/settings/use-12h-format"; defaultValue: true }
    ConfigurationValue { id: openKey; key: "/org/asteroidos/health/ui/open"; defaultValue: "" }
    ConfigurationValue { id: devKey; key: "/org/asteroidos/settings/developer-options"; defaultValue: false }
    ConfigurationValue { id: fromPhoneKey; key: "/org/asteroidos/health/settings-from-phone"; defaultValue: false }
    ConfigurationValue { id: pGender; key: "/org/asteroidos/health/profile/gender"; defaultValue: "" }
    ConfigurationValue { id: pHeight; key: "/org/asteroidos/health/profile/height-cm"; defaultValue: 0 }
    ConfigurationValue { id: pWeight; key: "/org/asteroidos/health/profile/weight-kg"; defaultValue: 0.0 }
    ConfigurationValue { id: pAge; key: "/org/asteroidos/health/profile/age"; defaultValue: 0 }
    ConfigurationValue { id: wId; key: "/org/asteroidos/weather/day0/id"; defaultValue: 0 }
    ConfigurationValue { id: wMax; key: "/org/asteroidos/weather/day0/max-temp"; defaultValue: 0 }
    ConfigurationValue { id: wMin; key: "/org/asteroidos/weather/day0/min-temp"; defaultValue: 0 }
    ConfigurationValue { id: fahrenheit; key: "/org/asteroidos/settings/use-fahrenheit"; defaultValue: false }
    ConfigurationValue { id: mainType; key: "/org/asteroidos/health/goals/main"; defaultValue: "" }
    ConfigurationValue { id: floorsGoal; key: "/org/asteroidos/health/goals/floors"; defaultValue: 0 }
    ConfigurationValue { id: caloriesGoal; key: "/org/asteroidos/health/goals/calories"; defaultValue: 0 }
    ConfigurationValue { id: distanceGoal; key: "/org/asteroidos/health/goals/distance-m"; defaultValue: 0 }
    ConfigurationValue { id: azmGoal; key: "/org/asteroidos/health/goals/azm"; defaultValue: 0 }

    TestCase {
        name: "HealthScreens"
        when: windowShown

        property string shots: "/tmp/w3hlth-shots"
        property var app: null
        // what checkTexts found wrong on the screens of the running test
        property var problems: []

        function typeName(o) {
            return String(o).replace(/_QML(TYPE)?_[0-9]+.*$/, "").replace(/\(0x.*$/, "")
        }

        function find(item, name) {
            if (!item)
                return null
            if (typeName(item) === name)
                return item
            var kids = item.children || []
            for (var i = 0; i < kids.length; i++) {
                var r = find(kids[i], name)
                if (r)
                    return r
            }
            return null
        }

        function byName(item, name) {
            if (!item)
                return null
            if (item.objectName === name)
                return item
            var kids = item.children || []
            for (var i = 0; i < kids.length; i++) {
                var r = byName(kids[i], name)
                if (r)
                    return r
            }
            return null
        }

        function findAll(item, pred, out) {
            out = out || []
            if (!item)
                return out
            if (pred(item))
                out.push(item)
            var kids = item.children || []
            for (var i = 0; i < kids.length; i++)
                findAll(kids[i], pred, out)
            return out
        }

        function visibleOnScreen(item) {
            for (var p = item; p; p = p.parent) {
                if (!p.visible || p.opacity === 0)
                    return false
                if (p === screen)
                    return true
            }
            return false
        }

        function shot(name) {
            wait(250)
            var img = grabImage(screen)
            if (shots)
                img.save(shots + "/" + name + ".png")
        }

        // every text fully inside the screen's height: inside the circle (not while scrolling:
        // overlapOnly), and over no other text
        function checkTexts(page, name, overlapOnly) {
            var texts = findAll(page, function(o) {
                return o.text !== undefined && o.contentWidth !== undefined && typeof o.text === "string"
                        && o.text.length > 0 && visibleOnScreen(o)
            })
            var rects = []
            for (var i = 0; i < texts.length; i++) {
                var t = texts[i]
                var dx = t.horizontalAlignment === Text.AlignHCenter ? (t.width - t.contentWidth) / 2 :
                         t.horizontalAlignment === Text.AlignRight ? t.width - t.contentWidth : 0
                // a Label with a fixed line height reports a content height beyond its line box: what is
                // drawn is inside the item's height
                var h0 = Math.min(t.contentHeight, t.height > 0 ? t.height : t.contentHeight)
                var dy = t.verticalAlignment === Text.AlignVCenter ? (t.height - h0) / 2 :
                         t.verticalAlignment === Text.AlignBottom ? t.height - h0 : 0
                var p = t.mapToItem(screen, dx, dy)
                // the size as drawn: a row of a ScalingList is scaled towards the edges of the screen
                var w0 = Math.min(t.contentWidth, t.width > 0 ? t.width : t.contentWidth)
                var q = t.mapToItem(screen, dx + w0, dy + h0)
                var r = { x: p.x, y: p.y, w: q.x - p.x, h: q.y - p.y, text: t.text }
                if (r.y < 0 || r.y + r.h > 384) {
                    if (overlapOnly && r.y + r.h > 0 && r.y < 384)
                        rects.push(r)
                    continue
                }
                // a scrolling page runs on under the round edge at the top and the bottom (stock too): only
                // what is between the time text and the bottom 55 px must be inside the circle
                if (r.y < 52 || r.y + r.h > 330) {
                    rects.push(r)
                    continue
                }
                var inset = r.h * 0.2
                var corners = [[r.x, r.y + inset], [r.x + r.w, r.y + inset], [r.x, r.y + r.h - inset], [r.x + r.w, r.y + r.h - inset]]
                for (var c = 0; c < (overlapOnly ? 0 : 4); c++) {
                    var ddx = corners[c][0] - 192
                    var ddy = corners[c][1] - 192
                    if (ddx * ddx + ddy * ddy > 190 * 190) {
                        problems.push(name + ": \"" + r.text + "\" is cut by the round edge at " + Math.round(corners[c][0]) + "," + Math.round(corners[c][1]))
                        break
                    }
                }
                rects.push(r)
            }
            for (var a = 0; a < rects.length; a++)
                for (var b = a + 1; b < rects.length; b++) {
                    var A = rects[a], B = rects[b]
                    var ox = Math.min(A.x + A.w, B.x + B.w) - Math.max(A.x, B.x)
                    var oy = Math.min(A.y + A.h, B.y + B.h) - Math.max(A.y, B.y)
                    if (ox > 1 && oy > 2)
                        problems.push(name + ": \"" + A.text + "\" overlaps \"" + B.text + "\"")
                }
            return rects.length
        }

        function init() {
            problems = []
            // a failed test leaves its page open: every test starts on the list
            if (app) {
                var s = byName(app, "pageStack")
                while (s && s.layers.length > 0) {
                    s.pop(s.currentLayer)
                    wait(600)
                }
            }
        }

        function cleanup() {
            compare(problems.join("; "), "")
        }

        function startApp() {
            if (app)
                app.destroy()
            wait(50)
            var c = Qt.createComponent(Qt.resolvedUrl("../src/main.qml"))
            compare(c.status, Component.Ready, c.errorString())
            app = c.createObject(host, { width: 384, height: 384 })
            verify(app)
            wait(300)
        }

        function stack() {
            var s = byName(app, "pageStack")
            verify(s)
            return s
        }

        // the page the stack shows, once its transition is over
        function currentPage(name) {
            var s = stack()
            wait(600)
            var page = s.currentLayer
            if (name)
                compare(typeName(page), name)
            return page
        }

        function todayPage() {
            var p = find(app, "TodayPage")
            verify(p)
            return p
        }

        function texts(item) {
            return findAll(item, function(o) {
                return o.text !== undefined && typeof o.text === "string" && o.text !== "" && o.contentWidth !== undefined && visibleOnScreen(o)
            }).map(function(o) { return o.text })
        }

        function iconOf(item) {
            return find(item, "Icon")
        }

        function colorIs(c, hex) {
            compare(String(c).toLowerCase(), hex.toLowerCase())
        }

        // scroll the Today list so that the row of `key` is in view and return its index
        function rowItem(page, key) {
            var rows = page.rows
            var index = -1
            for (var i = 0; i < rows.length; i++)
                if (rows[i].key === key && rows[i].type !== "goal")
                    index = i
            verify(index >= 0, key)
            page.list.positionViewAtIndex(index, ListView.Center)
            wait(150)
            return index
        }

        function tapCard(page, key) {
            rowItem(page, key)
            var card = byName(page, key === "settings" ? "settingsRow" : "card-" + key)
            verify(card, "card " + key)
            mouseClick(card, card.width / 2, Math.min(card.height / 2, 30))
            wait(100)
        }

        // the page of the top layer, popped back to the list
        function back() {
            var s = stack()
            s.pop(s.currentLayer)
            wait(600)
        }

        function openCard(key, pageName) {
            var page = todayPage()
            tapCard(page, key)
            return currentPage(pageName)
        }

        function test_0_loads() {
            goalKey.value = 8000
            use12h.value = true
            pGender.value = "male"
            pHeight.value = 180
            pWeight.value = 75.0
            pAge.value = 40
            wait(400)
            startApp()
            var page = todayPage()
            compare(HealthData.stepGoal, 8000)
            compare(page.rows.length, 14)
            shot("today-top")
        }

        // health-fitness-02, -20, -23: the Today list
        function test_1_todayList() {
            var page = todayPage()
            var keys = page.rows.map(function(r) { return r.type + ":" + r.key })
            compare(keys.join(" "), "goal:steps card:steps card:energy card:distance card:floors card:azm card:exercise card:hourly card:heartrate card:resting card:sleep card:skintemp card:cardioload settings:settings")
            var titles = page.rows.filter(function(r) { return r.type === "card" }).map(function(r) { return r.title })
            // R22-C (R19-C days): stock's Exercise days card is titled "Exercise" (D/ync.java:254, 0x7f140dee)
            compare(titles.join("|"), "Steps|Energy burned|Distance|Floors|Active Zone Minutes|Exercise|Hourly activity|Heart rate|Resting heart rate|Sleep|Skin temp variation|Cardio load")
            var steps = HealthData.stepsOf(HealthData.today)
            verify(steps > 1000)
            var r = page.rows
            // the main goal
            compare(r[0].value, HealthText.number(steps))
            compare(r[0].subtitle, HealthText.number(8000 - steps) + " left")
            verify(Math.abs(r[0].fraction - steps / 8000) < 1e-9)
            compare(r[1].value, HealthText.number(steps))
            var s = HealthData.summary(HealthData.today)
            compare(r[2].value, HealthText.number(Math.round(s.energyKcal)))
            compare(r[2].unit, "Cal")
            var imperial = HealthText.imperial
            compare(r[3].unit, imperial ? "mi" : "km")
            compare(r[3].value, (s.distanceM / (imperial ? 1609.344 : 1000)).toLocaleString(Qt.locale(), "f", 2))
            compare(r[4].value, "0")
            compare(r[5].value, String(s.azm))
            // R17 PH-W1: each activity card's ring is its value against its own goal (the defaults: the phone set
            // none), and its words "N left", "Goal met" or "N over goal"; R22-C: stock's goal arc, not capped
            var kcal = Math.round(s.energyKcal)
            compare(r[1].subtitle, HealthText.goalText(steps, 8000, "steps"))
            verify(Math.abs(r[1].progress - steps / 8000) < 1e-9, "steps ring " + r[1].progress)
            compare(r[2].subtitle, HealthText.goalText(kcal, 2000, "calories"))
            verify(Math.abs(r[2].progress - kcal / 2000) < 1e-9, "energy ring " + r[2].progress)
            compare(r[3].subtitle, HealthText.goalText(s.distanceM, 8047, "distance"))
            verify(Math.abs(r[3].progress - s.distanceM / 8047) < 1e-9, "distance ring " + r[3].progress)
            compare(r[4].subtitle, "10 left")
            compare(r[4].progress, 0)
            compare(r[5].subtitle, HealthText.goalText(s.azm, 22, "azm"))
            verify(Math.abs(r[5].progress - s.azm / 22) < 1e-9, "azm ring " + r[5].progress)
            var cardio = HealthData.cardioLoad(HealthData.today)
            compare(r[12].key, "cardioload")
            compare(r[12].subtitle, HealthText.cardioTargetText(cardio))
            if (cardio.hasTarget && cardio.high > 0)
                verify(Math.abs(r[12].progress - Math.min(1, (cardio.load || 0) / cardio.high)) < 1e-9)
            else // R22-C (R17-health L5): stock's score arc of the load over the maximum (60 unknown)
                verify(Math.abs(r[12].progress - Format.cardioScoreProgress(cardio.load || 0, 0)) < 1e-9)
            compare(r[12].scoreArc, true)
            // the other cards have no ring (R19 PH-W3: the heart rate card's arc is a range arc, not a ring)
            compare(r[6].progress, -1)
            compare(r[8].progress, -1)
            compare(r[1].segments.length, 0)
            // R19 PH-W2: the badges stock sets (its chip on the line under the value): the activity cards against their
            // goals, Hourly activity, the night's score band, Cardio load against its target; none on Exercise days,
            // Resting heart rate and Skin temp
            for (var a = 1; a <= 5; a++)
                compare(r[a].badge, Format.goalBadge(a === 1 ? steps : a === 2 ? kcal : a === 3 ? s.distanceM
                                                     : a === 4 ? (s.floors || 0) : s.azm,
                                                     [8000, 2000, 8047, 10, 22][a - 1]), r[a].key)
            compare(r[1].badge, steps >= 8000 ? "GOAL_MET" : "DEFAULT")
            compare(r[4].badge, "DEFAULT")
            compare(r[7].badge, s.hoursMet >= 9 ? "GOAL_MET" : "DEFAULT")
            compare(r[10].badge, "SLEEP_GOOD")
            compare(r[12].badge, Format.cardioBadge(cardio))
            compare(r[6].badge, "")
            compare(r[9].badge, "")
            compare(r[11].badge, "")
            verify(s.azm > 0)
            // R17 PH-W1: the card says the day's AZM against the daily goal; the weekly text is on the AZM page
            compare(r[5].subtitle, s.azm === 22 ? "Goal met"
                                                : HealthText.number(Math.abs(s.azm - 22)) + (s.azm > 22 ? " over goal" : " left"))
            // M4 WO-10: the days of this week with a workout that ended (the fixture's Run today, Bike yesterday and
            // Walk five days ago; the deleted one and the one still on do not count), of stock's goal of 3
            var dow = (HealthData.today.getDay() + 6) % 7
            var days = 1 + (dow >= 1 ? 1 : 0) + (dow >= 5 ? 1 : 0)
            // R22-C (R19-C days): stock's value and line (D/ync.java:253-258: 0x7f140dda, 0x7f140db5) and its discrete
            // segmented arc of the week round the icon
            compare(r[6].value, days + " of 3")
            compare(r[6].subtitle, "Days this week")
            compare(r[6].segments.join(" "), Format.exerciseDaysSegments(days, 3).join(" "))
            compare(r[6].discrete, true)
            compare(r[7].value, String(s.hoursMet))
            compare(r[7].subtitle, s.hoursMet >= 9 ? "Completed today" : s.hoursMet + " of 9 hr")
            compare(r[8].value, "100")
            compare(r[8].unit, "bpm")
            // R19 PH-W3: under the reading stock's zone chip (D/ydl.java:607-622: the zone's name), not its age
            compare(r[8].subtitle, ["Light", "Moderate", "Vigorous", "Peak"][HealthData.metrics.zoneForBpm(100)])
            compare(r[9].value, "52")
            compare(r[10].value, "7 hr")
            compare(r[10].subtitle, "Good")
            compare(r[10].textValue, true)
            // M4 WO-13: the morning's skin temperature variation (the fixtures: +0.3 of +-0.6), stock's words
            compare(r[11].key, "skintemp")
            compare(r[11].value, "In range")
            compare(r[11].subtitle, "Last sleep session")
            compare(r[11].unit, "")
            compare(r[11].textValue, true)
            compare(r[11].icon, "eos-health-skintemp")
            // R19 PH-W3: the range arc round the thermometer: the middle third lit, the night's place in it
            compare(r[11].segments.join(" "), "false true false")
            fuzzyCompare(r[11].marker, 1 / 3 + (0.31 + 0.6) / 1.2 / 3, 1e-6)
            colorIs(r[11].segmentColor, "#54D071")
            // stock's categories: FITNESS, HEALTH, WELLNESS (health-fitness-20)
            var cats = page.rows.filter(function(x) { return x.type === "card" }).map(function(x) { return x.category })
            compare(cats.join(" "), "fitness fitness fitness fitness fitness fitness fitness health health wellness health fitness")
            // no 'Overview' sentence header, no 'Heartrate' preview: the list starts with the ring
            var all = texts(page)
            verify(all.indexOf("Overview") < 0)
            verify(all.indexOf("Heartrate") < 0)
            verify(all.length > 2)
            verify(checkTexts(page, "today-top") > 1)
            // black page: no mesh, the page colour is the theme's black (design-tokens-07)
            compare(app.meshBackground, false)
            colorIs(app.backgroundColor, "#000000")
        }

        function test_2_goalRing() {
            var page = todayPage()
            page.list.positionViewAtBeginning()
            wait(900)
            var arc = byName(page, "goalArc")
            verify(arc)
            var steps = HealthData.stepsOf(HealthData.today)
            // the ring has filled once (a spring), to the share of the goal, in the FITNESS colour
            verify(Math.abs(arc.sweepAngle - 360 * steps / 8000) < 0.5, "sweep " + arc.sweepAngle)
            colorIs(arc.color, "#43DCD0")
            var value = byName(page, "goalValue")
            colorIs(value.color, "#43DCD0")
            compare(value.text, HealthText.number(steps))
            var card = byName(page, "goalCard")
            verify(card.width > 300 && card.height > 200)
            // the ring rests: nothing animates while the list is still
            var moving = findAll(app, function(o) { return o.running === true && o.interval !== undefined })
            compare(moving.length, 0, "running timers: " + moving.length)
            shot("today-ring")
        }

        // R17 PH-W1: the goals the phone sets move the cards' rings and words (stock: the account's goals); the
        // rendered card's ring follows
        function test_2a_activityGoalsFromThePhone() {
            var page = todayPage()
            var s = HealthData.summary(HealthData.today)
            var steps = HealthData.stepsOf(HealthData.today)
            var kcal = Math.round(s.energyKcal)
            verify(steps > 100 && kcal > 100 && s.distanceM > 100)
            try {
                floorsGoal.value = 8
                tryVerify(function () { return page.rows[4].subtitle === "8 left" }, 5000)
                goalKey.value = steps
                tryVerify(function () { return page.rows[1].subtitle === "Goal met" }, 5000)
                compare(page.rows[1].progress, 1)
                goalKey.value = steps - 100
                tryVerify(function () { return page.rows[1].subtitle === "100 over goal" }, 5000)
                caloriesGoal.value = kcal * 2
                // the energy grows with the time of day (the resting burn): the card's own value at the rebuild
                tryVerify(function () {
                    var c = page.rows[2]
                    var k = Number(c.value.replace(/[^0-9]/g, ""))
                    return k >= kcal && c.subtitle === HealthText.goalText(k, kcal * 2, "calories")
                            && Math.abs(c.progress - k / (kcal * 2)) < 1e-9
                }, 5000)
                var dGoal = Math.round(s.distanceM * 4)
                distanceGoal.value = dGoal
                tryVerify(function () { return Math.abs(page.rows[3].progress - s.distanceM / dGoal) < 1e-9 }, 5000)
                compare(page.rows[3].subtitle, HealthText.goalText(s.distanceM, dGoal, "distance"))
                azmGoal.value = Math.max(1, s.azm)
                tryVerify(function () { return page.rows[5].subtitle === (s.azm > 0 ? "Goal met" : "1 left") }, 5000)
                // the card on the screen draws the steps ring full
                page.list.positionViewAtBeginning()
                var card = null
                tryVerify(function () { card = byName(page, "card-steps"); return card !== null }, 5000)
                var ring = byName(card, "cardRing")
                verify(ring.visible)
                // R22-C: stock's goal arc past the goal (the step goal is 100 under the day's steps here): the lap past it
                // in tertiaryDim over the whole arc in primaryDim, and the check in the gap
                var lap = (steps / (steps - 100)) % 1
                tryVerify(function () { return Math.abs(ring.sweepAngle - 298.8 * lap) < 1e-6 }, 3000)
                colorIs(ring.color, "#6DD58C")
                colorIs(byName(card, "cardTrack").color, "#A8C7FA")
                verify(byName(card, "cardGoalCheck").visible)
                shot("today-activity-goals")
            } finally {
                floorsGoal.value = 0
                caloriesGoal.value = 0
                distanceGoal.value = 0
                azmGoal.value = 0
                goalKey.value = 8000
            }
            tryVerify(function () { return page.rows[4].subtitle === "10 left" }, 5000)
            tryVerify(function () { return page.rows[1].subtitle === HealthText.goalText(steps, 8000, "steps") }, 5000)
        }

        // R5 E-18: the main goal is the phone's type (stock's PrimaryGoalType): the ring shows that metric, in its
        // unit, and opens its page; with none set it is steps again
        function test_2b_mainGoalOfAnotherType() {
            mainType.value = "floors"
            floorsGoal.value = 8
            var page = todayPage()
            page.list.positionViewAtBeginning()
            tryVerify(function () { var c = byName(page, "goalCard"); return c && c.iconName === "eos-health-floors" }, 5000)
            var floors = HealthData.summary(HealthData.today).floors || 0
            var card = byName(page, "goalCard")
            compare(card.caption, "Floors")
            compare(byName(page, "goalValue").text, HealthText.number(floors))
            compare(byName(page, "goalSubtitle").text, HealthText.goalText(floors, 8, "floors"))
            var arc = byName(page, "goalArc")
            wait(900)
            verify(Math.abs(arc.sweepAngle - 360 * Math.min(1, floors / 8)) < 0.5, "sweep " + arc.sweepAngle)
            shot("today-ring-floors")
            mouseClick(card, card.width / 2, card.height / 2)
            currentPage("MetricDetailPage")
            back()
            mainType.value = "distance"
            tryVerify(function () { var c = byName(todayPage(), "goalCard"); return c && c.iconName === "eos-health-distance" }, 5000)
            compare(byName(todayPage(), "goalValue").text, HealthText.distanceText(HealthData.summary(HealthData.today).distanceM || 0))
            shot("today-ring-distance")
            // back to none set; each key's change rebuilds the list once: let both land before the next test scrolls
            floorsGoal.value = 0
            wait(800)
            mainType.value = ""
            tryVerify(function () { var c = byName(todayPage(), "goalCard"); return c && c.iconName === "eos-health-steps" }, 5000)
            wait(1500)
            todayPage().list.positionViewAtBeginning()
            wait(600)
        }

        function test_3_cardColours() {
            var page = todayPage()
            var want = { steps: "#43DCD0", energy: "#43DCD0", distance: "#43DCD0", floors: "#43DCD0", azm: "#43DCD0",
                         exercise: "#43DCD0", hourly: "#43DCD0", heartrate: "#2BC7F7", resting: "#2BC7F7", sleep: "#D8B9FF",
                         skintemp: "#2BC7F7", cardioload: "#43DCD0" }
            // R19 PH-W3: a range arc tints its icon in the arc's colour (D/pqs.java b(): the icon's tint is the arc's):
            // the heart in its zone's (the fixture's 100 bpm is Light: the HEALTH blue), the thermometer in range green
            want.heartrate = ["#2BC7F7", "#54D071", "#FFBA2B", "#E46962"][HealthData.metrics.zoneForBpm(100)]
            want.skintemp = "#54D071"
            // R22-C: a goal or score arc's icon is the arc's colour, stock's primaryDim (D/mxq.java cU() bbm.a(.., d)),
            // the Exercise days icon its discrete arc's (HIGHLIGHT once the three days are in)
            want.steps = want.energy = want.distance = want.floors = want.azm = want.sleep = want.cardioload = "#A8C7FA"
            var exDays = Format.exerciseWeek(HealthData.weekWorkouts(HealthData.today), Format.weekStartMs(HealthData.today.getTime())).done
            want.exercise = exDays >= 3 ? "#6DD58C" : "#A8C7FA"
            for (var key in want) {
                rowItem(page, key)
                var card = byName(page, "card-" + key)
                verify(card, key)
                colorIs(iconOf(card).color, want[key])
                // the surface is the Material 3 card surface, never white or transparent
                colorIs(card.containerColor, "#2F3036")
                compare(card.width > 300, true)
            }
            colorIs(HealthPalette.fitness.main, "#43DCD0")
            colorIs(HealthPalette.fitness.mid, "#00867D")
            colorIs(HealthPalette.fitness.dark, "#00504B")
            colorIs(HealthPalette.fitness.deep, "#00201E")
            colorIs(HealthPalette.fitness.light, "#90F4EA")
            colorIs(HealthPalette.health.main, "#2BC7F7")
            colorIs(HealthPalette.health.mid, "#0081A8")
            colorIs(HealthPalette.health.dark, "#004D68")
            colorIs(HealthPalette.health.deep, "#001F2D")
            colorIs(HealthPalette.health.light, "#BDE9FF")
            colorIs(HealthPalette.wellness.main, "#D8B9FF")
            colorIs(HealthPalette.wellness.mid, "#8D62C5")
            colorIs(HealthPalette.wellness.dark, "#5A2F90")
            colorIs(HealthPalette.wellness.deep, "#290055")
            colorIs(HealthPalette.wellness.light, "#EDDCFF")
            colorIs(HealthPalette.tileHealth, "#94D6FF")
            colorIs(HealthPalette.tileFitness, "#80F7DD")
            colorIs(HealthPalette.tileWellness, "#E5C7FF")
            colorIs(HealthPalette.track, "#2D3130")
            colorIs(HealthPalette.label, "#BEC8C6")
            colorIs(HealthPalette.text, "#DADCE0")
        }

        // R19 PH-W3: the segments of a range arc on a card (stock's frame, D/pqs.java:18-19 and :472: 288 degrees from
        // 126, the gap at the bottom), each lit in `lit` or the track (lighter than the card)
        function checkSegments(card, lit, colour) {
            for (var i = 0; i < lit.length; i++) {
                var seg = byName(card, "cardSegment" + i)
                verify(seg, "segment " + i)
                verify(seg.visible, "segment " + i + " shown")
                // unlit: stock's range track, surfaceContainerHigh (D/twc.java:76), seen on the card
                colorIs(seg.color, lit[i] ? colour : String(Theme.color.surfaceContainerHigh))
            }
            verify(!byName(card, "cardSegment" + lit.length), "no segment " + lit.length)
            verify(String(Theme.color.surfaceContainerHigh) !== String(card.containerColor))
            compare(byName(card, "cardSegment0").startAngle, 126)
            var last = byName(card, "cardSegment" + (lit.length - 1))
            fuzzyCompare(last.startAngle + last.sweepAngle, 126 + 288, 1e-6)
            // a gap between the segments, none at the arc's two ends
            for (var k = 1; k < lit.length; k++) {
                var a = byName(card, "cardSegment" + (k - 1)), b = byName(card, "cardSegment" + k)
                verify(b.startAngle - (a.startAngle + a.sweepAngle) > 3, "gap " + k)
            }
            // no goal ring under a range arc
            verify(!byName(card, "cardRing").visible)
        }

        // the marker's centre on the ring at `at` (0..1) of the arc, white, the card's colour cut round it
        function checkMarker(card, at) {
            var mk = byName(card, "cardMarker")
            verify(mk.visible, "marker shown")
            colorIs(mk.color, "#ffffff")
            var icon = byName(card, "cardIcon")
            var c = mk.mapToItem(icon, mk.width / 2, mk.height / 2)
            var angle = (126 + 288 * at) * Math.PI / 180
            var r = icon.width / 2 - Theme.dp(1)
            verify(Math.abs(c.x - (icon.width / 2 + r * Math.cos(angle))) < 1, "marker x " + c.x)
            verify(Math.abs(c.y - (icon.height / 2 + r * Math.sin(angle))) < 1, "marker y " + c.y)
            colorIs(byName(card, "cardMarkerCut").color, String(card.containerColor))
        }

        // R19 PH-W3: stock's heart rate card (D/ydl.java:631-685): 4 segments round the heart lit up to the reading's
        // zone in the zone's colour, the reading's place on them, the heart in that colour, and the zone chip
        function test_3a_heartZoneArc() {
            var page = todayPage()
            var row = page.rows[8]
            compare(row.key, "heartrate")
            // the fixture's latest reading (100 bpm, 5 minutes ago): the zone is sensorlogd's own (zoneForBpm)
            var zone = HealthData.metrics.zoneForBpm(100)
            var rest = HealthData.metrics.restingHr(), max = HealthData.metrics.maxHr()
            verify(rest > 30 && max > rest + 50, rest + " " + max)
            var reserve = max - rest
            var starts = [rest, rest + 0.40 * reserve, rest + 0.60 * reserve, rest + 0.85 * reserve, max]
            var lit = [0, 1, 2, 3].map(function (i) { return i <= zone })
            compare(row.segments.join(" "), lit.join(" "))
            fuzzyCompare(row.marker, (zone + (100 - starts[zone]) / (starts[zone + 1] - starts[zone])) / 4, 1e-9)
            var colours = ["#2BC7F7", "#54D071", "#FFBA2B", "#E46962"]
            var on = ["#001F2D", "#002110", "#271900", "#410E0B"]
            colorIs(row.segmentColor, colours[zone])
            compare(row.badge, ["HEART_RATE_ZONE_LIGHT", "HEART_RATE_ZONE_MODERATE", "HEART_RATE_ZONE_VIGOROUS",
                                "HEART_RATE_ZONE_PEAK"][zone])
            rowItem(page, "heartrate")
            var card = byName(page, "card-heartrate")
            verify(card)
            checkSegments(card, lit, colours[zone])
            checkMarker(card, row.marker)
            colorIs(iconOf(card).color, colours[zone])
            // the chip: the zone's name on the zone's colour, its text in the zone's "on" colour (vaa.y)
            var chip = byName(card, "cardBadge")
            verify(chip.visible)
            colorIs(chip.color, colours[zone])
            compare(chip.radius, Theme.dp(10))
            var text = byName(card, "cardBadgeText")
            compare(text.text, ["Light", "Moderate", "Vigorous", "Peak"][zone])
            colorIs(text.color, on[zone])
            verify(chip.width >= text.implicitWidth + 2 * Theme.dp(4) - 0.5)
            // no plain subtitle besides the chip
            verify(!byName(card, "cardSubtitle").visible)
            verify(checkTexts(page, "today-heart-zone", true) > 0)
            shot("today-heart-zone")
            // the zone colours (stock's ProtectedColors heartRateZone*, D/usn.java:287)
            for (var i = 0; i < 4; i++) {
                colorIs(HealthPalette.zones[i], colours[i])
                colorIs(HealthPalette.zoneTexts[i], on[i])
            }
        }

        // R19 PH-W3: the skin temp card's range arc: the fixture's morning in range (+0.31 of -0.6..+0.6)
        function test_3b_skinTempArc() {
            var page = todayPage()
            rowItem(page, "skintemp")
            var card = byName(page, "card-skintemp")
            verify(card)
            checkSegments(card, [false, true, false], "#54D071")
            checkMarker(card, 1 / 3 + (0.31 + 0.6) / 1.2 / 3)
            // a card without a badge keeps its plain subtitle ("Last sleep session")
            verify(!byName(card, "cardBadge").visible)
            compare(byName(card, "cardSubtitle").text, "Last sleep session")
            colorIs(HealthPalette.skinTempBelow, "#90BAFF")
            colorIs(HealthPalette.skinTempInRange, "#54D071")
            colorIs(HealthPalette.skinTempAbove, "#FFBA2B")
            shot("today-skintemp-arc")
        }

        // R19 PH-W3: a card in each arc mode, from the card alone: every zone, a side of the skin range, no arc
        function test_3c_cardArcModes() {
            var c = Qt.createComponent(Qt.resolvedUrl("../src/ui/MetricCard.qml"))
            compare(c.status, Component.Ready, c.errorString())
            var made = []
            function make(props) {
                var card = c.createObject(bench, props)
                verify(card)
                made.push(card)
                wait(50)
                return card
            }
            var colours = ["#2BC7F7", "#54D071", "#FFBA2B", "#E46962"]
            var names = ["HEART_RATE_ZONE_LIGHT", "HEART_RATE_ZONE_MODERATE", "HEART_RATE_ZONE_VIGOROUS", "HEART_RATE_ZONE_PEAK"]
            try {
                for (var z = 0; z < 4; z++) {
                    var lit = [0, 1, 2, 3].map(function (i) { return i <= z })
                    var card = make({ width: 300, title: "Heart rate", iconName: "eos-health-heart", category: "health",
                                      value: "120", unit: "bpm", subtitle: "Zone", segments: lit,
                                      segmentColor: colours[z], iconColor: colours[z], marker: (z + 0.5) / 4,
                                      badge: names[z] })
                    checkSegments(card, lit, colours[z])
                    checkMarker(card, (z + 0.5) / 4)
                    colorIs(byName(card, "cardBadge").color, colours[z])
                    colorIs(byName(card, "cardBadgeText").color, HealthPalette.zoneTexts[z])
                }
                // a discrete arc (stock vhv: above the range): no marker, the plain icon colour
                var above = make({ width: 300, title: "Skin temp variation", category: "health", value: "Above range",
                                   textValue: true, subtitle: "Last sleep session", segments: [false, false, true],
                                   segmentColor: "#FFBA2B" })
                checkSegments(above, [false, false, true], "#FFBA2B")
                verify(!byName(above, "cardMarker").visible)
                colorIs(iconOf(above).color, "#2BC7F7")
                // no arc: the icon alone, no segment, no chip for an empty or DEFAULT badge
                var plain = make({ width: 300, title: "Heart rate", category: "health", value: "- -", subtitle: "",
                                   badge: "DEFAULT" })
                verify(!byName(plain, "cardSegment0"))
                verify(!byName(plain, "cardMarker").visible)
                verify(!byName(plain, "cardBadge").visible)
            } finally {
                for (var k = 0; k < made.length; k++)
                    made[k].destroy()
            }
        }

        // R19 PH-W2: the chips on the screen: the steps card's line in DEFAULT's colours (and GOAL_MET's once the goal
        // is reached), the night's score band, a plain line where stock has no badge
        function test_3d_badgeChips() {
            var page = todayPage()
            function chipOf(key) {
                rowItem(page, key)
                var card = byName(page, "card-" + key)
                verify(card, key)
                return card
            }
            var steps = HealthData.stepsOf(HealthData.today)
            verify(steps < 8000)
            var card = chipOf("steps")
            var chip = byName(card, "cardBadge")
            verify(chip.visible)
            colorIs(chip.color, "#7FCFFF")
            colorIs(byName(card, "cardBadgeText").color, "#001D35")
            compare(byName(card, "cardBadgeText").text, HealthText.goalText(steps, 8000, "steps"))
            verify(!byName(card, "cardSubtitle").visible)
            card = chipOf("sleep")
            colorIs(byName(card, "cardBadge").color, "#90BAFF")
            compare(byName(card, "cardBadgeText").text, "Good")
            colorIs(byName(card, "cardBadgeText").color, "#001944")
            card = chipOf("exercise")
            verify(!byName(card, "cardBadge").visible)
            verify(byName(card, "cardSubtitle").visible)
            shot("today-badges")
            try {
                goalKey.value = Math.max(1, steps)
                tryVerify(function () { return page.rows[1].badge === "GOAL_MET" }, 5000)
                card = chipOf("steps")
                tryVerify(function () { return String(byName(card, "cardBadge").color).toUpperCase() === "#6DD58C" }, 3000)
                colorIs(byName(card, "cardBadgeText").color, "#072711")
                compare(byName(card, "cardBadgeText").text, "Goal met")
                verify(checkTexts(page, "today-goal-met", true) > 0)
                shot("today-goal-met")
            } finally {
                goalKey.value = 8000
            }
            tryVerify(function () { return page.rows[1].badge === "DEFAULT" }, 5000)
        }

        function test_4_scrollList() {
            var page = todayPage()
            for (var i = 0; i < page.rows.length; i++) {
                page.list.positionViewAtIndex(i, ListView.Beginning)
                page.list.contentY -= 40
                // the rows' edge scaling settles (150 ms was too short on a loaded build server)
                wait(400)
                verify(checkTexts(page, "today-row" + i, true) > 0)
                if (i === 2 || i === 6 || i === 9 || i === 10)
                    shot("today-row" + i)
            }
        }

        // every card opens its page
        function test_5_cardsOpen() {
            var pages = { steps: "StepsDetailPage", energy: "MetricDetailPage", distance: "MetricDetailPage",
                          floors: "MetricDetailPage", azm: "MetricDetailPage", exercise: "ExerciseDaysPage",
                          hourly: "MetricDetailPage",
                          heartrate: "HeartrateDetailPage", resting: "RestingHeartRatePage", sleep: "SleepDetailPage",
                          skintemp: "SkinTempPage", cardioload: "CardioLoadPage",
                          settings: "HealthSettingsPage" }
            for (var key in pages) {
                var page = openCard(key, pages[key])
                verify(checkTexts(page, "open-" + key) > 1, key)
                shot("open-" + key)
                back()
                compare(stack().layers.length, 0)
                verify(todayPage().visible)
            }
        }

        // the goal ring opens the steps page too
        function test_6_ringOpens() {
            var page = todayPage()
            page.list.positionViewAtBeginning()
            wait(200)
            var ring = byName(page, "goalCard")
            mouseClick(ring, ring.width / 2, ring.height / 2)
            currentPage("StepsDetailPage")
            back()
        }

        // the page at rest runs nothing: no repeating timer anywhere (battery, M1)
        function noTimers(page, what) {
            var running = findAll(page, function(o) { return o.running === true && o.interval !== undefined })
            compare(running.length, 0, what + ": running timers")
        }

        // bring an item of a HealthPage into the middle of the screen, then tap it
        function tapItem(page, item) {
            var y = item.mapToItem(page.flickable.contentItem, 0, 0).y
            page.flickable.contentY = Math.max(0, y - 150)
            wait(200)
            mouseClick(item, item.width / 2, Math.min(item.height / 2, 40))
            wait(300)
        }

        function dayOf(daysAgo) {
            return Stats.addDays(HealthData.today, -daysAgo)
        }

        // the chart labels of a day chart
        function axisLabels(chart) {
            return findAll(chart, function(o) {
                return o.role === "bodyExtraSmall" && typeof o.text === "string" && o.text !== "" && o.mapToItem(chart, 0, 0).y >= chart.plotHeight - 1
            }).sort(function(a, b) { return a.mapToItem(chart, 0, 0).x - b.mapToItem(chart, 0, 0).x }).map(function(o) { return o.text })
        }

        // health-fitness-09, -13, -25: the steps page
        function test_7_steps() {
            use12h.value = true
            wait(300)
            var page = openCard("steps", "StepsDetailPage")
            compare(page.title, "Steps")
            noTimers(page, "steps")
            var steps = HealthData.stepsOf(HealthData.today)
            var block = byName(page, "stepsToday")
            compare(block.valueLabel.text, HealthText.number(steps))
            compare(block.noteLabel.text, HealthText.number(8000 - steps) + " left")
            colorIs(block.valueLabel.color, "#43DCD0")
            // the best day and best hour of the week, found here from the summaries
            var bestSteps = 0, bestAgo = -1, hourSteps = 0, hourAgo = -1, hourAt = -1, sum = 0, n = 0
            for (var i = 6; i >= 0; i--) {
                var s = HealthData.summary(dayOf(i))
                if (s.steps > 0) {
                    sum += s.steps
                    n++
                }
                if (s.steps > 0 && s.steps >= bestSteps) {
                    bestSteps = s.steps
                    bestAgo = i
                }
                for (var h = 0; h < 24; h++)
                    if (s.hourSteps[h] > 0 && s.hourSteps[h] >= hourSteps) {
                        hourSteps = s.hourSteps[h]
                        hourAgo = i
                        hourAt = h
                    }
            }
            compare(bestAgo, 1 + 4)       // the 12,034 steps of the fifth day back
            verify(hourSteps > 0)
            var avg = byName(page, "stepsAverage")
            compare(avg.captionLabel.text, "Average steps")
            compare(avg.valueLabel.text, HealthText.number(Math.round(sum / n)))
            var bd = byName(page, "stepsBestDay")
            compare(bd.captionLabel.text, "Best day")
            compare(bd.valueLabel.text, HealthText.number(bestSteps))
            // R22-C (p-l10n WO-10): the locale's order for the weekday, day and month
            compare(bd.noteLabel.text, TimeFormat.date(dayOf(bestAgo), "MMMEEEEd"))
            verify(bd.noteLabel.text.length > 4)
            var bh = byName(page, "stepsBestHour")
            compare(bh.captionLabel.text, "Best hour")
            compare(bh.valueLabel.text, HealthText.number(hourSteps))
            var hd = dayOf(hourAgo)
            compare(bh.noteLabel.text, TimeFormat.hour(new Date(hd.getFullYear(), hd.getMonth(), hd.getDate(), hourAt)))
            // the order: today, the day chart, the week, the average, the best day, the best hour
            var chart = byName(page, "stepsDayChart")
            var week = byName(page, "stepsWeekChart")
            var ys = [block, chart, week, avg, bd, bh].map(function(o) { return o.mapToItem(page.column, 0, 0).y })
            for (var k = 1; k < ys.length; k++)
                verify(ys[k] > ys[k - 1], "block order " + ys)
            // the week: 7 days, today's bar the bright one, the goal line at the goal (8,000)
            compare(week.days.length, 7)
            compare(week.selected, 6)
            compare(week.goal, 8000)
            verify(week.ticks[week.ticks.length - 1] >= bestSteps && bestSteps > 11000)
            colorIs(week.barColor, "#43DCD0")
            colorIs(chart.barColor, "#43DCD0")
            compare(chart.bars.length, 24)
            // the hour axis in the user's 12-hour format (health-fitness-13)
            var labels = axisLabels(chart)
            compare(labels.length, 4, "labels " + labels)
            verify(/^12\s?am$/i.test(labels[0]) && /^6\s?am$/i.test(labels[1]) && /^12\s?pm$/i.test(labels[2]) && /^6\s?pm$/i.test(labels[3]), "12 h " + labels)
            use12h.value = false
            wait(400)
            labels = axisLabels(chart)
            verify(/^0?0$/.test(labels[0]) && /^0?6$/.test(labels[1]) && /^12$/.test(labels[2]) && /^18$/.test(labels[3]), "24 h " + labels)
            compare(TimeFormat.hour(new Date(2026, 5, 1, 15)).replace(/^0/, ""), "15")
            use12h.value = true
            wait(400)
            labels = axisLabels(chart)
            verify(/^6\s?pm$/i.test(labels[3]), "12 h again " + labels)
            // no day arrows, no swipes between days: stock shows today and the week (health-fitness-25)
            compare(find(page, "DayNavigator"), null)
            compare(find(page, "DaySwipeArea"), null)
            shot("steps-top")
            page.flickable.contentY = chart.mapToItem(page.flickable.contentItem, 0, 0).y - 120
            wait(300)
            shot("steps-chart")
            checkTexts(page, "steps-chart", true)
            page.flickable.contentY = bd.mapToItem(page.flickable.contentItem, 0, 0).y - 120
            wait(300)
            shot("steps-best")
            checkTexts(page, "steps-best", true)
            // a swipe across the page is the back swipe, as everywhere in stock: it does not move to another day
            mouseDrag(screen, 100, 250, 180, 0, Qt.LeftButton, Qt.NoModifier, 30)
            wait(900)
            compare(stack().layers.length, 0)
            compare(HealthData.stepsOf(HealthData.today), steps)
        }

        // health-fitness-08, -13, -23: the heart rate page
        function test_8_heartRate() {
            var page = openCard("heartrate", "HeartrateDetailPage")
            compare(page.title, "Heart Rate")
            noTimers(page, "heart rate")
            var d = HealthData.heartDay(HealthData.today)
            // the sensor runs while the page is shown; here there is none: the latest logged reading
            compare(page.live, true)
            var bpm = byName(page, "bpmValue")
            compare(bpm.text, "100")
            colorIs(bpm.color, "#2BC7F7")
            compare(byName(page, "bpmNote").text, "5 min ago")
            page.liveBpm = 72
            compare(bpm.text, "72")
            compare(byName(page, "bpmNote").visible, false)
            page.liveBpm = 0
            compare(bpm.text, "100")
            var range = byName(page, "hrRange")
            compare(range.captionLabel.text, "Heart rate range")
            compare(range.valueLabel.text, d.min + " - " + d.max)
            compare(range.valueLabel.text, "49 - 150")
            compare(range.unit, "bpm")
            // the line chart of today: one reading a minute, 0..1 of the day, the HEALTH blue
            var chart = byName(page, "hrDayChart")
            verify(chart.points.length > 100)
            var px = chart.points.map(function(p) { return p.x })
            verify(px.every(function(x, i) { return x >= 0 && x <= 1 && (i === 0 || x > px[i - 1]) }), "points in time order")
            verify(chart.points.every(function(p) { return p.y >= 49 && p.y <= 150 }))
            colorIs(chart.lineColor, "#2BC7F7")
            compare(chart.bars.length, 0)
            // the zones: the minutes of today in each, and the zone note
            var s = HealthData.summary(HealthData.today)
            compare(byName(page, "zoneMinutes0").text, s.zoneLight + " min")
            compare(byName(page, "zoneMinutes1").text, s.zoneModerate + " min")
            compare(byName(page, "zoneMinutes2").text, s.zoneVigorous + " min")
            compare(byName(page, "zoneMinutes3").text, s.zonePeak + " min")
            // the workout (7:00-7:40, a reading a minute) is 11 minutes moderate and 30 vigorous for the profile
            compare(s.zoneModerate + ":" + s.zoneVigorous + ":" + s.zonePeak, "11:30:0")
            verify(s.zoneLight >= 50 && s.zoneLight <= 200, "light " + s.zoneLight)
            compare(byName(page, "zoneNote").text, "Heart rate zones based on age and your " + HealthData.metrics.restingHr() + " bpm RHR.")
            verify(HealthData.metrics.restingHr() >= 50 && HealthData.metrics.restingHr() <= 54)
            var all = texts(page)
            // the footer of stock
            var footer = byName(page, "hrFooter")
            compare(footer.text, "For more Heart rate data, open the Gadgetbridge mobile app")
            // the week's zones: 7 stacked bars
            var week = byName(page, "hrZoneWeek")
            compare(week.stacks.length, 7)
            compare(week.stacks[6][1].value, s.zoneModerate)
            colorIs(week.stacks[6][1].color, "#2BC7F7")
            // the old three screens and the day arrows are gone
            compare(find(page, "DayNavigator"), null)
            compare(find(page, "SectionFlickable"), null)
            // order: live value, range, line chart, zones, week, footer
            var ys = [bpm, range, chart, byName(page, "zoneRow0"), week, footer].map(function(o) { return o.mapToItem(page.column, 0, 0).y })
            for (var k = 1; k < ys.length; k++)
                verify(ys[k] > ys[k - 1], "block order " + ys)
            shot("hr-top")
            page.flickable.contentY = chart.mapToItem(page.flickable.contentItem, 0, 0).y - 150
            wait(300)
            shot("hr-chart")
            checkTexts(page, "hr-chart", true)
            page.flickable.contentY = byName(page, "zoneRow0").mapToItem(page.flickable.contentItem, 0, 0).y - 120
            wait(300)
            shot("hr-zones")
            checkTexts(page, "hr-zones", true)
            page.flickable.contentY = footer.mapToItem(page.flickable.contentItem, 0, 0).y - 200
            wait(300)
            shot("hr-week")
            back()
            // the sensor is only there while the page is
            compare(find(app, "HrmSensor"), null)
        }

        function test_9_resting() {
            var page = openCard("resting", "RestingHeartRatePage")
            compare(page.title, "Resting heart rate")
            noTimers(page, "resting")
            var sum = 0, n = 0
            for (var i = 6; i >= 0; i--) {
                var r = HealthData.restingOf(dayOf(i))
                if (r > 0) {
                    sum += r
                    n++
                }
            }
            verify(n >= 3)
            compare(byName(page, "restingToday").valueLabel.text, "52")
            compare(byName(page, "restingToday").captionLabel.text, "Today")
            var avg = byName(page, "restingAverage")
            compare(avg.captionLabel.text, "Average resting HR")
            compare(avg.valueLabel.text, String(Math.round(sum / n)))
            compare(avg.noteLabel.text, "Last 7 days")
            colorIs(avg.valueLabel.color, "#2BC7F7")
            var week = byName(page, "restingWeek")
            compare(week.line, true)
            compare(week.days.length, 7)
            colorIs(week.markColor, "#2BC7F7")
            shot("resting")
            back()
        }

        // the cards that share a page
        function test_a_metricPages() {
            var s = HealthData.summary(HealthData.today)
            var page = openCard("energy", "MetricDetailPage")
            compare(page.title, "Energy burned")
            compare(byName(page, "metricToday").valueLabel.text, HealthText.number(Math.round(s.energyKcal)))
            compare(byName(page, "metricToday").unit, "Cal")
            compare(byName(page, "metricToday").captionLabel.text, "Today")
            compare(byName(page, "metricWeekChart").days.length, 7)
            colorIs(byName(page, "metricWeekChart").barColor, "#43DCD0")
            verify(byName(page, "metricAverage").valueLabel.text !== HealthText.none)
            back()
            page = openCard("distance", "MetricDetailPage")
            compare(page.title, "Distance")
            compare(byName(page, "metricToday").unit, HealthText.imperial ? "mi" : "km")
            compare(byName(page, "metricToday").valueLabel.text, (s.distanceM / (HealthText.imperial ? 1609.344 : 1000)).toLocaleString(Qt.locale(), "f", 2))
            shot("metric-distance")
            back()
            page = openCard("floors", "MetricDetailPage")
            compare(page.title, "Floors")
            // no floors climbed today: '- -'
            compare(byName(page, "metricToday").valueLabel.text, HealthText.none)
            back()
            page = openCard("azm", "MetricDetailPage")
            compare(page.title, "Active Zone Minutes")
            compare(byName(page, "metricToday").valueLabel.text, String(s.azm))
            compare(byName(page, "metricToday").noteLabel.text, HealthText.number(HealthData.azmWeek(HealthData.today)) + " of 150 this week")
            back()
            page = openCard("hourly", "MetricDetailPage")
            compare(page.title, "Hourly activity")
            compare(byName(page, "metricToday").valueLabel.text, String(s.hoursMet))
            compare(byName(page, "metricToday").unit, "hr")
            compare(byName(page, "metricToday").noteLabel.text, s.hoursMet >= 9 ? "Completed today" : s.hoursMet + " of 9 hr")
            var chart = byName(page, "metricDayChart")
            compare(chart.visible, true)
            compare(chart.goal, 250)
            compare(chart.bars.length, 24)
            // the week's goal line: the 9 hours that count
            compare(byName(page, "metricWeekChart").goal, 9)
            shot("metric-hourly")
            // R5 E-21: the day's most inactive span, under the day's chart
            var span = HealthData.inactiveOf(HealthData.today)
            var block = byName(page, "mostInactive")
            compare(block.visible, span.minutes > 0)
            compare(block.captionLabel.text, "Most inactive today")
            if (span.minutes === 0) {
                // the fixture's readings are 10 minutes apart (the watch's come every few seconds), so it has no span
                // of worn minutes: one is put in the day's cache to see the block as it shows one
                var t0 = new Date(HealthData.today)
                t0.setHours(10, 12, 0, 0)
                span = { startMs: t0.getTime(), endMs: t0.getTime() + 148 * 60000, minutes: 148 }
                HealthData._store.inactive[Stats.dayKey(HealthData.today)] = span
                HealthData.version++
                wait(100)
            }
            verify(block.visible)
            compare(block.valueLabel.text, HealthText.durationText(span.minutes))
            compare(block.noteLabel.text, TimeFormat.time(new Date(span.startMs)) + " - " + TimeFormat.time(new Date(span.endMs)))
            verify(block.mapToItem(page, 0, 0).y > chart.mapToItem(page, 0, 0).y)
            page.flickable.contentY = block.mapToItem(page.flickable.contentItem, 0, 0).y - 120
            shot("metric-hourly-inactive")
            HealthData.refresh()
            back()
        }

        // R5 E-09: the Cardio load card (the last of the list) and its page: the day's load, its target or the days to
        // one, the week
        function test_9c_cardioLoad() {
            var c = HealthData.cardioLoad(HealthData.today)
            var page = todayPage()
            var r = page.rows
            var row = r[r.length - 2]
            compare(row.key, "cardioload")
            compare(row.title, "Cardio load")
            compare(row.value, HealthText.number(c.load))
            compare(row.subtitle, HealthText.cardioTargetText(c))
            var p = openCard("cardioload", "CardioLoadPage")
            compare(p.title, "Cardio load")
            noTimers(p, "cardio load")
            var today = byName(p, "cardioToday")
            compare(today.valueLabel.text, HealthText.number(c.load))
            if (c.hasTarget) {
                compare(today.noteLabel.text, HealthText.cardioStateText(c))
                compare(today.noteBottom, HealthText.cardioTargetText(c))
            } else {
                compare(today.noteLabel.text, HealthText.cardioTargetText(c))
                compare(today.noteBottom, "")
            }
            compare(byName(p, "cardioWeekChart").days.length, 7)
            colorIs(today.valueLabel.color, "#43DCD0")
            compare(byName(p, "cardioRange").visible, c.hasTarget === true)
            shot("cardio-load")
            back()
        }

        // M4 WO-13: the Skin temp variation page (stock SkinTempDetailsViewModel): the state, the week against the
        // personal range, 'In range this week'
        function test_9b_skinTemp() {
            var page = openCard("skintemp", "SkinTempPage")
            compare(page.title, "Skin temp variation")
            noTimers(page, "skintemp")
            var st = byName(page, "skinTempState")
            compare(st.valueLabel.text, "In range")
            compare(st.noteLabel.text, "Last sleep session")
            colorIs(st.valueLabel.color, "#2BC7F7")
            compare(byName(page, "skinTempExplain").visible, false)
            var week = byName(page, "skinTempWeek")
            verify(week.visible)
            compare(week.days.length, 7)
            var marks = week.days.map(function(d) { return d.hasMark ? String(d.mark) : "-" })
            compare(marks.join(" "), "- - - 0.1 - 1.1 0.3")
            compare(week.days[6].lo, -0.6)
            compare(week.days[6].hi, 0.6)
            compare(week.ticks, [-2, 0, 2])
            colorIs(week.markColor, "#2BC7F7")
            verify(byName(page, "skinTempLegend").visible)
            var inRange = byName(page, "skinTempInRange")
            compare(inRange.captionLabel.text, "In range this week")
            compare(inRange.valueLabel.text, "2 of 3 days")
            shot("skintemp")
            // the watch's unit: Fahrenheit (a difference: x 1.8)
            fahrenheit.value = true
            wait(400)
            marks = week.days.map(function(d) { return d.hasMark ? String(d.mark) : "-" })
            compare(marks.join(" "), "- - - 0.2 - 2.1 0.6")
            compare(week.ticks, [-3, 0, 3])
            fahrenheit.value = false
            wait(300)
            checkTexts(page, "skintemp", true)
            back()
        }

        function test_b_sleep() {
            use12h.value = true
            wait(300)
            var page = openCard("sleep", "SleepDetailPage")
            compare(page.title, "Sleep")
            noTimers(page, "sleep")
            var d = byName(page, "sleepDuration")
            compare(d.captionLabel.text, "Last night's sleep")
            compare(d.valueLabel.text, "7 hr")
            compare(d.noteLabel.text, "Good")
            // R22-C (R19-C goalchip): stock's goal chip under it, the time asleep against the night's own goal (the
            // fixture's 7 hr of 8: "Goal not met"); no "Goal: ..." line with a night (R5 E-22 keeps it without one)
            compare(d.badge, HealthData.sleep().main.asleepMin >= HealthData.sleepGoalOf(HealthData.sleep())
                             ? "GOAL_MET" : "SLEEP_GOAL_NOT_MET")
            compare(d.badgeLabel.text, "Goal not met")
            verify(d.badgeChip.visible)
            compare(d.noteBottom, "")
            colorIs(d.valueLabel.color, "#D8B9FF")
            var bed = byName(page, "sleepBedtime")
            var wake = byName(page, "sleepWake")
            compare(bed.captionLabel.text, "Bedtime")
            compare(wake.captionLabel.text, "Wake up")
            verify(/^11:10\s?pm$/i.test(bed.valueLabel.text), bed.valueLabel.text)
            verify(/^6:40\s?am$/i.test(wake.valueLabel.text), wake.valueLabel.text)
            compare(texts(byName(page, "stage0")).join("|").indexOf("Awake") >= 0, true)
            compare(byName(page, "stageValue0").text, "30 min · 7%")
            compare(byName(page, "stageValue1").text, "1 hr 30 min · 20%")
            compare(byName(page, "stageValue2").text, "4 hr · 53%")
            compare(byName(page, "stageValue3").text, "1 hr 30 min · 20%")
            use12h.value = false
            wait(400)
            verify(/^23:10$/.test(bed.valueLabel.text), bed.valueLabel.text)
            verify(/^0?6:40$/.test(wake.valueLabel.text), wake.valueLabel.text)
            use12h.value = true
            wait(300)
            shot("sleep-top")
            page.flickable.contentY = 250
            wait(300)
            shot("sleep-stages")
            checkTexts(page, "sleep-stages", true)
            back()
        }

        // R19 PH-W6: a night without stages shows stock's classic levels (D/aahx.java:97-150, D/aaia.java:78): the
        // fixture's night of today-5 (01:30-04:00, 145 minutes asleep, 4 Restless in 2 spells, 5 Awake in 1), as
        // sensorlogd's loader reads it from health.db
        function test_b2_classicSleep() {
            var night = HealthData._sleepLoader.forDate(dayOf(5))
            verify(night.valid)
            compare(night.main.levels, "classic")
            compare(night.main.restlessCount, 2)
            compare(night.main.restlessMin, 4)
            compare(night.main.awakeCount, 1)
            compare(night.main.awakeMin, 5)
            compare(night.main.levelAsleepMin, 141)
            compare(night.main.asleepMin, 145)
            compare(night.main.stages.map(function (s) { return s.name }).join(" "),
                    "Asleep Restless Asleep Awake Asleep Restless Asleep")
            // last night has stages: "Sleep stages" and four rows
            compare(HealthData.sleep().main.levels, "stages")
            var page = openCard("sleep", "SleepDetailPage")
            compare(byName(page, "sleepLevelsLabel").text, "Sleep stages")
            verify(byName(page, "stage3"))
            page.night = night
            wait(300)
            compare(byName(page, "sleepDuration").valueLabel.text, "2 hr 25 min")
            compare(byName(page, "sleepLevelsLabel").text, "Tracked sleep")
            compare(texts(byName(page, "stage0")).join("|"), "Awake|1 time for 5 min")
            compare(texts(byName(page, "stage1")).join("|"), "Restless|2 times for 4 min")
            compare(texts(byName(page, "stage2")).join("|"), "Asleep|2 hr 21 min")
            verify(!byName(page, "stage3"))
            // stock's level colours (IconColor SLEEP_STAGE_AWAKE, _RESTLESS, _ASLEEP)
            colorIs(byName(page, "stageDot0").color, "#FF9BBB")
            colorIs(byName(page, "stageDot1").color, "#FFBA2B")
            colorIs(byName(page, "stageDot2").color, "#D8B9FF")
            colorIs(HealthPalette.sleepAwake, "#FF9BBB")
            colorIs(HealthPalette.sleepRestless, "#FFBA2B")
            colorIs(HealthPalette.sleepAsleep, "#D8B9FF")
            // the spells: one, or none (the minutes alone)
            compare(page.spellsText(0, 0), "0 min")
            compare(page.spellsText(3, 75), "3 times for 1 hr 15 min")
            page.flickable.contentY = Math.max(0, byName(page, "sleepLevelsLabel").mapToItem(page.flickable.contentItem, 0, 0).y - 60)
            wait(300)
            shot("sleep-classic")
            checkTexts(page, "sleep-classic", true)
            back()
        }

        function confText() {
            var x = new XMLHttpRequest()
            x.open("GET", "file:///tmp/w3hlth/home/.config/asteroid/sensorlogd.conf", false)
            x.send()
            return x.responseText
        }

        // health-fitness-24: one list, changes at once, no Save button
        function test_c_settings() {
            devKey.value = false
            wait(300)
            var page = openCard("settings", "HealthSettingsPage")
            compare(page.title, "Settings")
            var all = texts(page)
            verify(all.indexOf("Daily step goal") >= 0)
            compare(all.indexOf("Enable steps goal"), -1)
            compare(all.indexOf("UI settings"), -1)
            compare(all.indexOf("Logger settings"), -1)
            compare(findAll(page, function(o) { return typeName(o) === "IconButton" }).length, 0)
            compare(byName(page, "goalRow").secondaryText, "8,000")
            compare(byName(page, "remindersRow").text, "Reminders to move")
            compare(byName(page, "remindersRow").checked, false)
            compare(byName(page, "highRow").text, "High heart rate")
            compare(byName(page, "highRow").checked, true)
            compare(byName(page, "lowRow").text, "Low heart rate")
            compare(byName(page, "lowRow").checked, true)
            // none set: stock's defaults
            compare(byName(page, "highRow").secondaryText, "120 bpm")
            compare(byName(page, "lowRow").secondaryText, "50 bpm")
            // stock has no logging row, with Developer options on or off
            compare(byName(page, "loggingRow"), null)
            shot("settings-top")
            // a switch applies at once: no Save, the daemon's file has it
            tapItem(page, byName(page, "remindersRow"))
            compare(HealthData.settings.remindersEnabled, true)
            verify(/\[reminders\][^\[]*enabled=true/.test(confText()), confText())
            tapItem(page, byName(page, "highRow"))
            compare(HealthData.settings.hrAlertHighEnabled, false)
            verify(/highEnabled=false/.test(confText()))
            tapItem(page, byName(page, "lowRow"))
            compare(HealthData.settings.hrAlertLowEnabled, false)
            // and back to stock's defaults
            for (var key in { remindersRow: 1, highRow: 1, lowRow: 1 })
                tapItem(page, byName(page, key))
            compare(HealthData.settings.remindersEnabled, false)
            compare(HealthData.settings.hrAlertHighEnabled, true)
            compare(HealthData.settings.hrAlertLowEnabled, true)
            // Developer options on: still no extra row (DECISIONS rule 2)
            devKey.value = true
            wait(400)
            compare(byName(page, "loggingRow"), null)
            compare(texts(page).indexOf("Logging"), -1)
            devKey.value = false
            back()
        }

        // R8 E-29: once the phone sent the reminders or the heart rate thresholds (btsyncd sets
        // health/settings-from-phone), the watch has no rows of its own for them, as stock (Today's settings
        // have only Sign out); the goal row stays
        function test_c_settingsPhone() {
            fromPhoneKey.value = true
            wait(300)
            var page = openCard("settings", "HealthSettingsPage")
            compare(page.fromPhone, true)
            verify(byName(page, "goalRow").visible)
            for (var key in { remindersRow: 1, highRow: 1, lowRow: 1 })
                compare(byName(page, key).visible, false, key)
            var all = texts(page)
            verify(all.indexOf("Daily step goal") >= 0)
            compare(all.indexOf("Reminders to move"), -1)
            compare(all.indexOf("High heart rate"), -1)
            compare(all.indexOf("Low heart rate"), -1)
            // nothing below the goal row takes room
            var col = byName(page, "healthColumn")
            var goal = byName(page, "goalRow")
            compare(col.height, goal.y + goal.height)
            shot("settings-from-phone")
            // the daemon's own settings are not touched by hiding the rows
            compare(HealthData.settings.remindersEnabled, false)
            compare(HealthData.settings.hrAlertHighEnabled, true)
            // a phone that no longer owns them (the key reset): the rows are back at once
            fromPhoneKey.value = false
            tryCompare(byName(page, "remindersRow"), "visible", true)
            verify(byName(page, "highRow").visible)
            verify(byName(page, "lowRow").visible)
            back()
        }

        // the one goal: a full-screen stepper, 500 to 50,000, applied at once
        function test_d_stepGoal() {
            var page = openCard("settings", "HealthSettingsPage")
            tapItem(page, byName(page, "goalRow"))
            var goalPage = currentPage("StepGoalPage")
            var st = byName(goalPage, "goalStepper")
            compare(st.from, 500)
            compare(st.to, 50000)
            compare(st.stepSize, 500)
            compare(st.value, 8000)
            compare(byName(goalPage, "goalValue").text, "8,000")
            st.step(500)
            tryCompare(goalKey, "value", 8500)
            compare(HealthData.stepGoal, 8500)
            compare(byName(goalPage, "goalValue").text, "8,500")
            shot("step-goal")
            st.step(-500)
            tryCompare(goalKey, "value", 8000)
            back()
            // the list has the goal too
            compare(byName(page, "goalRow").secondaryText, "8,000")
            back()
            compare(todayPage().rows[0].subtitle, HealthText.number(8000 - HealthData.stepsOf(HealthData.today)) + " left")
        }

        // the launcher's tile and the Morning Brief notification open a page by the open key
        function test_e_openRequest() {
            openKey.value = "heartrate@" + Date.now()
            var hr = currentPage("HeartrateDetailPage")
            wait(300)
            compare(openKey.value, "")
            back()
            // an old request is ignored, so is a page that does not exist
            openKey.value = "heartrate@" + (Date.now() - 120000)
            wait(600)
            compare(stack().layers.length, 0)
            openKey.value = "nothing@" + Date.now()
            wait(600)
            compare(stack().layers.length, 0)
            // the Morning Brief: the greeting, the weather, last night, yesterday
            wId.value = 800
            wMax.value = 295
            wMin.value = 285
            fahrenheit.value = false
            wait(400)
            openKey.value = "morning@" + Date.now()
            var page = currentPage("MorningBriefPage")
            compare(page.title, "Morning Brief")
            compare(byName(page, "greeting").text, "Good morning! Here’s how your day is shaping up.")
            var weather = byName(page, "briefWeather")
            compare(weather.visible, true)
            compare(weather.value, "22° / 12°")
            compare(iconOf(weather).name, "ios-sunny-outline")
            compare(byName(page, "briefSleep").value, "7 hr")
            compare(byName(page, "briefSleep").subtitle, "Good")
            var y = HealthData.stepsOf(dayOf(1))
            compare(byName(page, "briefSteps").value, HealthText.number(y))
            compare(byName(page, "briefSteps").title, "Yesterday")
            compare(byName(page, "briefSteps").subtitle, HealthText.distanceText(HealthData.summary(dayOf(1)).distanceM))
            // R5 E-10: stock's pages in its order: the landing, sleep, exercise, weather, the outro
            var order = ["briefLanding", "greeting", "briefSleep", "briefSteps", "briefExercise", "briefWeather", "briefOutro"]
            for (var o = 1; o < order.length; o++)
                verify(byName(page, order[o - 1]).mapToItem(page, 0, 0).y < byName(page, order[o]).mapToItem(page, 0, 0).y,
                       order[o - 1] + " above " + order[o])
            compare(byName(page, "briefExercise").title, "Exercise days")
            compare(byName(page, "briefOutro").text, HealthText.outroText(HealthData.today))
            fahrenheit.value = true
            wait(400)
            compare(weather.value, "72° / 54°")
            shot("morning-top")
            page.flickable.contentY = 200
            wait(300)
            shot("morning-cards")
            checkTexts(page, "morning-cards", true)
            page.flickable.contentY = page.flickable.contentHeight - page.height
            wait(300)
            shot("morning-outro")
            // a card of the brief opens that card's page
            var sleepCard = byName(page, "briefSleep")
            page.flickable.contentY = Math.max(0, sleepCard.mapToItem(page.flickable.contentItem, 0, 0).y - 120)
            wait(300)
            mouseClick(sleepCard, sleepCard.width / 2, 30)
            currentPage("SleepDetailPage")
            back()
            back()
            // without weather the weather card is left out
            wMax.value = 0
            wait(400)
            openKey.value = "morning@" + Date.now()
            page = currentPage("MorningBriefPage")
            compare(byName(page, "briefWeather").visible, false)
            back()
            fahrenheit.value = false
        }

        // the cards of the list come back from a settled stack: restart the app and compare
        function test_f_restart() {
            startApp()
            var page = todayPage()
            compare(page.rows.length, 14)
            noTimers(page, "today")
            // no sensor is on while the list is the page: the heart rate sensor is the heart rate page's
            compare(find(app, "HrmSensor"), null)
        }

        // A change of the Health profile after the first read is seen on every day HealthData keeps (it
        // keeps the days before yesterday when the files change), not only today's and yesterday's
        // R19 (c-health R7): the app left open over midnight: when the display comes on on a later day than the data's,
        // the new day is read (stock's Today follows the date); off and on the same day reads nothing again
        function test_h_dayChangeWhileOpen() {
            var page = todayPage()
            var display = HealthData._display
            verify(display, "HealthData watches the display")
            var v = HealthData.version
            display.state = MceDisplay.DisplayOff
            display.state = MceDisplay.DisplayOn
            wait(100)
            compare(HealthData.version, v)
            var now = new Date()
            var todaySteps = HealthText.number(HealthData.stepsOf(HealthData.today))
            // the data as read before midnight: the list shows that day
            HealthData.today = Stats.addDays(now, -1)
            HealthData.version++
            var yesterdaySteps = HealthText.number(HealthData.stepsOf(Stats.addDays(now, -1)))
            verify(yesterdaySteps !== todaySteps)
            tryVerify(function () { return page.rows[1].value === yesterdaySteps }, 3000)
            v = HealthData.version
            // the display goes off: nothing yet; it comes on: today's
            display.state = MceDisplay.DisplayOff
            wait(100)
            compare(HealthData.version, v)
            display.state = MceDisplay.DisplayOn
            tryVerify(function () { return HealthData.version > v }, 3000)
            compare(Stats.dayKey(HealthData.today), Stats.dayKey(new Date()))
            tryVerify(function () { return page.rows[1].value === todaySteps }, 3000)
        }

        function test_g_profileChangeSeenOnEveryDay() {
            var old = Stats.addDays(HealthData.today, -3)
            var h0 = pHeight.value
            var first = HealthData.summary(old).strideM
            compare(HealthData.metrics.summary(old).strideM, first)
            pHeight.value = h0 === 190 ? 185 : 190
            tryVerify(function () {
                var m = HealthData.metrics.summary(old).strideM
                return m !== first && HealthData.summary(old).strideM === m
            }, 5000, "the new height on a day read before it")
            pHeight.value = h0
            tryVerify(function () {
                return HealthData.metrics.summary(old).strideM === first && HealthData.summary(old).strideM === first
            }, 5000, "the height as it was")
        }
    }
}
