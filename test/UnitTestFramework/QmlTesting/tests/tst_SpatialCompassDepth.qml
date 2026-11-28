import QtQuick
import QtTest
import "../../../../src/FlightMap/Widgets" as Instruments

Item {
    width: 420
    height: 420

    Instruments.SpatialCompass {
        id: dial
        anchors.fill: parent
        headingDeg: 164
        pitchDeg: 50
        rollDeg: 185
        projectionFillOpacity: 0
    }

    TestCase {
        name: "SpatialCompassDepth"
        when: windowShown

        function sample(image, x, y) {
            return image.pixel(Math.floor(x * image.width / dial.width), Math.floor(y * image.height / dial.height))
        }

        function test_groundAxesReachCenter() {
            dial.valid = false
            try {
                // On both sides of the origin, even the innermost part of each radius is visible.
                tryVerify(() => {
                    const image = grabImage(dial)
                    const background = sample(image, 202, 202)
                    return [[202, 210], [218, 210], [210, 202], [210, 218]].every(
                        point => sample(image, point[0], point[1]).b > background.b + 0.08)
                })
            } finally {
                dial.valid = true
            }
        }

        function test_guideCrossesUpperFacets() {
            // Both pixels are inside the guide and the opaque hull. Their depth order is opposite.
            tryVerify(() => sample(grabImage(dial), 216, 202).r > 0.6)
            const before = grabImage(dial)
            const hidden = sample(before, 216, 202)
            const visible = sample(before, 230, 210)
            dial.projectionFillOpacity = 1
            tryVerify(() => sample(grabImage(dial), 230, 210).b > visible.b + 0.04)
            compare(sample(grabImage(dial), 216, 202), hidden)
        }
    }
}
