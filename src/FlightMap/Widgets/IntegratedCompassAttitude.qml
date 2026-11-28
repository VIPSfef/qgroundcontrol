import QtQuick

import QGroundControl
import QGroundControl.Controls
import QGroundControl.FlyView
import QGroundControl.FlightMap

Item {
    id:             control
    implicitWidth:  (compassRadius * 2) + attitudeSpacing + attitudeSize
    implicitHeight: implicitWidth

    property alias attitudeSize:                rollIndicator.attitudeSize
    property alias attitudeSpacing:             rollIndicator.attitudeSpacing
    property real extraInset:                   attitudeSize + attitudeSpacing
    property real extraValuesWidth:             compassRadius
    property real defaultCompassRadius:         (mainWindow.width * 0.15) / 2
    property real maxCompassRadius:             ScreenTools.defaultFontPixelHeight * 7 / 2
    property real compassRadius:                Math.min(defaultCompassRadius, maxCompassRadius)
    property real compassBorder:                ScreenTools.defaultFontPixelHeight / 2
    property var  vehicle:                      globals.activeVehicle
    property var  qgcPal:                       QGroundControl.globalPalette
    property bool usedByMultipleVehicleList:    false

    property real _totalAttitudeSize: attitudeSize + attitudeSpacing

    IntegratedAttitudeIndicator {
        id:                     rollIndicator
        x:                      -_totalAttitudeSize
        attitudeAngleDegrees:   vehicle ? vehicle.roll.rawValue : 0
        compassRadius:          control.compassRadius
    }

    IntegratedAttitudeIndicator {
        x:                      -_totalAttitudeSize
        // Negated: rotating the indicator 90° clockwise moves its zero tick to the right of the
        // compass but leaves the sweep direction clockwise, which would draw nose up as downward.
        attitudeAngleDegrees:   vehicle ? -vehicle.pitch.rawValue : 0
        compassRadius:          control.compassRadius
        attitudeSize:           control.attitudeSize
        attitudeSpacing:        control.attitudeSpacing
        transformOrigin:        Item.Center
        rotation:               90
    }

    Rectangle {
        y:      _totalAttitudeSize
        width:  compassRadius * 2
        height: width
        radius: width / 2
        color:  qgcPal.window

        QGCCompassWidget {
            visible:                    control.usedByMultipleVehicleList
            size:                       parent.width - compassBorder
            vehicle:                    control.vehicle
            usedByMultipleVehicleList:  control.usedByMultipleVehicleList
            anchors.centerIn:           parent
        }

        SpatialCompass {
            anchors.centerIn: parent
            width: parent.width - compassBorder
            height: width
            visible: !control.usedByMultipleVehicleList
            lightMode: control.qgcPal.globalTheme === QGCPalette.Light
            readonly property var currentVehicle: visible ? control.vehicle : null
            readonly property var settings: QGroundControl.settingsManager.flyViewSettings
            readonly property bool showCues: settings.showAdditionalIndicatorsCompass.value && !!currentVehicle
            valid: !!currentVehicle && !currentVehicle.vehicleLinkManager.communicationLost
            headingDeg: currentVehicle ? currentVehicle.heading.rawValue : NaN
            pitchDeg: currentVehicle ? currentVehicle.pitch.rawValue : NaN
            rollDeg: currentVehicle ? currentVehicle.roll.rawValue : NaN
            noseUp: settings.lockNoseUpCompass.value
            homeDeg: showCues ? currentVehicle.headingToHome.rawValue : NaN
            waypointDeg: showCues ? currentVehicle.headingToNextWP.rawValue : NaN
            courseDeg: showCues && currentVehicle.groundSpeed.rawValue >= 0.5
                       ? currentVehicle.gps.courseOverGround.rawValue : NaN
        }
    }
}
