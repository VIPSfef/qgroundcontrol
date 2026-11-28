import QtQuick

Canvas {
    id: dial
    required property real headingDeg
    required property real pitchDeg
    required property real rollDeg
    property bool valid: true
    property bool noseUp: false
    property real homeDeg: NaN
    property real waypointDeg: NaN
    property real courseDeg: NaN
    property bool lightMode: false

    // Outdoor / Indoor colors, paired by role. Rebuilt only when the QGC theme changes.
    readonly property var dialColors: ({
        bezel:         lightMode ? "#e3eaee" : "#101317",
        ticks:         lightMode ? "#273b49" : "#ccd3da",
        field:         lightMode ? "#f7fafb" : "#182330",
        rim:           lightMode ? "#415969" : "#95a6b6",
        nearAxis:      lightMode ? "#405b70" : "#90a0af",
        farAxis:       lightMode ? "#647582" : "#586a7a",
        headingMarker: lightMode ? "#ae2419" : "#ed4647",
        markerStripe:  lightMode ? "#ffffff" : "#fff5ee",
        north:         lightMode ? "#10232f" : "#f5f7fa",
        text:          lightMode ? "#10232f" : "#ffffff",
        textHalo:      lightMode ? "#ffffff" : "#14202b",
        guide:         lightMode ? "#005c70" : "#60cde4",
        course:        lightMode ? "#005980" : "#68cfff",
        waypoint:      lightMode ? "#13633e" : "#6ee3ab",
        belly:         lightMode ? "#a97448" : "#c19879",
        bellyRim:      lightMode ? "#593f2d" : "#eff6ff",
        bellySeam:     lightMode ? "#47301f" : "#634c3d",
        leftFace:      lightMode ? "#7394a9" : "#edf4fa",
        rightFace:     lightMode ? "#446d87" : "#bed5e5",
        rightTail:     lightMode ? "#365569" : "#8ba5b9",
        leftTail:      lightMode ? "#607f91" : "#a9bdca"
    })

    // Bezel appearance. Sizes and positions below are fractions of the dial diameter.
    readonly property int bezelStepDegrees: 10
    readonly property color headingMarkerColor: dialColors.headingMarker
    readonly property real headingMarkerHalfWidth: 0.02
    readonly property real headingTextScale: 0.073
    // Right/top anchor of the heading text, measured from the dial's top-left corner.
    readonly property point headingTextAnchor: Qt.point(0.98, 0.89)

    // Shading between the nose and its bearing on the equator.
    readonly property color projectionColor: dialColors.guide
    property real projectionFillOpacity: 0.55
    // The flat belly carries two subtle seams. The upper facets have no painted edges.
    readonly property real undersideLineWidth: 0.0026
    readonly property real undersideLineOpacity: 0.30

    // Unit directions are constant even while telemetry changes.
    readonly property var bezelTicks: {
        const ticks = []
        const step = Math.max(1, bezelStepDegrees)
        for (let degrees = 0; degrees < 360; degrees += step) {
            const radians = degrees * Math.PI / 180
            ticks.push({ x: Math.sin(radians), y: -Math.cos(radians),
                         inner: degrees % 90 === 0 ? 0.414 : degrees % 30 === 0 ? 0.430 : 0.453 })
        }
        return ticks
    }

    onHeadingDegChanged: requestPaint()
    onPitchDegChanged: requestPaint()
    onRollDegChanged: requestPaint()
    onValidChanged: requestPaint()
    onNoseUpChanged: requestPaint()
    onHomeDegChanged: requestPaint()
    onWaypointDegChanged: requestPaint()
    onCourseDegChanged: requestPaint()
    onProjectionFillOpacityChanged: requestPaint()
    onDialColorsChanged: requestPaint()
    onBezelTicksChanged: requestPaint()
    onHeadingMarkerColorChanged: requestPaint()
    onHeadingMarkerHalfWidthChanged: requestPaint()
    onHeadingTextScaleChanged: requestPaint()
    onHeadingTextAnchorChanged: requestPaint()
    onVisibleChanged: if (visible) requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d")
        ctx.reset()
        ctx.clearRect(0, 0, width, height)
        const size = Math.min(width, height)
        if (size < 1) return
        const r = 0.40 * size
        const cx = width / 2, cy = height / 2
        const rad = Math.PI / 180
        const hasHeading = valid && isFinite(headingDeg)
        const live = hasHeading && isFinite(pitchDeg) && isFinite(rollDeg)
        const view = (noseUp && hasHeading ? headingDeg : 0) * rad
        const cv = Math.cos(view), sv = Math.sin(view)
        const tilt = 24 * rad, ct = Math.cos(tilt), st = Math.sin(tilt)
        const ink = dialColors
        const axisWidth = Math.max(lightMode ? 1 : 0.65, size * 0.0035)
        // East, north, up -> a fixed oblique view; depth increases toward the observer.
        function project(e, n, u) {
            const far = e * sv + n * cv
            return { x: cx + r * (e * cv - n * sv),
                     y: cy - r * (far * st + u * ct),
                     z: -far * ct + u * st }
        }
        function textAt(text, x, y, color, pixels) {
            ctx.fillStyle = color
            ctx.font = "bold " + Math.round(pixels) + "px sans-serif"
            ctx.textAlign = "center"
            ctx.textBaseline = "middle"
            if (lightMode) {
                ctx.lineJoin = "round"
                ctx.strokeStyle = ink.textHalo
                ctx.lineWidth = Math.max(1.4, pixels * 0.12)
                ctx.strokeText(text, x, y)
            }
            ctx.fillText(text, x, y)
        }
        function equator(front) {
            // Two quarter-ellipse Beziers meet at the north/south extremum.
            const k = 0.55228475
            const halfHeight = front ? r * st : -r * st
            ctx.beginPath()
            ctx.moveTo(cx - r, cy)
            ctx.bezierCurveTo(cx - r, cy + k * halfHeight, cx - k * r, cy + halfHeight, cx, cy + halfHeight)
            ctx.bezierCurveTo(cx + k * r, cy + halfHeight, cx + r, cy + k * halfHeight, cx + r, cy)
            ctx.strokeStyle = front ? ink.nearAxis : ink.farAxis
            ctx.lineWidth = axisWidth
            ctx.stroke()
        }
        const outer = size * 0.490
        ctx.beginPath()
        ctx.arc(cx, cy, outer, 0, Math.PI * 2)
        ctx.fillStyle = ink.bezel
        ctx.fill()
        ctx.beginPath()
        for (const tick of bezelTicks) {
            ctx.moveTo(cx + size * tick.inner * tick.x, cy + size * tick.inner * tick.y)
            ctx.lineTo(cx + size * 0.479 * tick.x, cy + size * 0.479 * tick.y)
        }
        ctx.strokeStyle = ink.ticks
        ctx.lineWidth = Math.max(lightMode ? 1.25 : 0.8, size * 0.005)
        ctx.stroke()

        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, Math.PI * 2)
        ctx.fillStyle = ink.field
        ctx.fill()
        ctx.strokeStyle = ink.rim
        ctx.lineWidth = Math.max(1, size * 0.008)
        ctx.stroke()
        equator(false)

        const visibleFaces = []
        // Under orthographic projection, depth varies linearly across every flat surface.
        // Subtract only the portions of the opaque faces that lie nearer than the item being drawn.
        function clipBehindFaces(origin, dzdx, dzdy) {
            function depthDifference(point) {
                return point.z - origin.z - (point.x - origin.x) * dzdx - (point.y - origin.y) * dzdy - 1e-8
            }
            ctx.beginPath()
            ctx.rect(0, 0, width, height)
            for (const polygon of visibleFaces) {
                const nearer = []
                let a = polygon[0], da = depthDifference(a)
                for (let i = polygon.length - 1; i >= 0; --i) {
                    const b = polygon[i], db = depthDifference(b)
                    if ((da > 0) !== (db > 0)) {
                        const t = da / (da - db)
                        nearer.push({ x: a.x + t * (b.x - a.x), y: a.y + t * (b.y - a.y) })
                    }
                    if (db > 0) nearer.push(b)
                    a = b
                    da = db
                }
                if (nearer.length < 3) continue
                ctx.moveTo(nearer[0].x, nearer[0].y)
                for (let i = 1; i < nearer.length; ++i) ctx.lineTo(nearer[i].x, nearer[i].y)
                ctx.closePath()
            }
            ctx.clip()
        }
        function depthLine(a, b, color, opacity, strokeWidth) {
            const dx = b.x - a.x, dy = b.y - a.y
            const lengthSquared = dx * dx + dy * dy
            if (lengthSquared < 0.01) return
            const slope = (b.z - a.z) / lengthSquared
            ctx.save()
            clipBehindFaces(a, dx * slope, dy * slope)
            ctx.beginPath()
            ctx.moveTo(a.x, a.y)
            ctx.lineTo(b.x, b.y)
            ctx.strokeStyle = color
            ctx.lineWidth = strokeWidth
            ctx.globalAlpha = opacity
            ctx.stroke()
            ctx.restore()
        }
        const origin = {x: cx, y: cy, z: 0}
        function groundAxes() {
            ctx.save()
            // At zero altitude, depth depends only on screen y. All four radii share one clip.
            clipBehindFaces(origin, 0, ct / (r * st))
            ctx.lineWidth = axisWidth
            for (const edge of [project(0, 1, 0), project(1, 0, 0), project(0, -1, 0), project(-1, 0, 0)]) {
                ctx.beginPath()
                ctx.moveTo(cx, cy)
                ctx.lineTo(edge.x, edge.y)
                ctx.strokeStyle = edge.z >= 0 ? ink.nearAxis : ink.farAxis
                ctx.stroke()
            }
            ctx.restore()
        }
        if (live) {
            const h = headingDeg * rad, p = pitchDeg * rad, b = rollDeg * rad
            const sh = Math.sin(h), ch = Math.cos(h), sp = Math.sin(p), cp = Math.cos(p)
            const sb = Math.sin(b), cb = Math.cos(b)
            // Model coordinates are forward, right, up. A positive roll lowers the right wing.
            function vertex(fwd, right, up) {
                const rightLevel = right * cb + up * sb
                const upLevel = up * cb - right * sb
                return project(sh * cp * fwd + ch * rightLevel - sh * sp * upLevel,
                               ch * cp * fwd - sh * rightLevel - ch * sp * upLevel,
                               sp * fwd + cp * upLevel)
            }
            function face(points, color, shade) {
                const a = points[0], b = points[1], c = points[2]
                // The convex solid has no overlapping front faces under orthographic projection.
                const ux = (b.x - a.x) / r, uy = (b.y - a.y) / r
                const vx = (c.x - a.x) / r, vy = (c.y - a.y) / r
                const nz = ux * vy - uy * vx
                if (nz <= 0) return false
                if (shade) {
                    // A fixed light above and to the left reveals rotation without changing the mesh.
                    const uz = b.z - a.z, vz = c.z - a.z
                    const nx = uy * vz - uz * vy, ny = uz * vx - ux * vz
                    const incidence = (-0.59 * nx - 0.57 * ny + 0.57 * nz) / Math.hypot(nx, ny, nz)
                    color = Qt.darker(color, 1 / (0.82 + 0.18 * incidence))
                }
                ctx.beginPath()
                ctx.moveTo(a.x, a.y)
                for (let i = 1; i < points.length; ++i) ctx.lineTo(points[i].x, points[i].y)
                ctx.closePath()
                ctx.fillStyle = color
                ctx.fill()
                visibleFaces.push(points)
                return true
            }
            const noseLength = 0.88
            const rim = project(sh, ch, 0)
            const tip = vertex(noseLength, 0, 0)

            const tail = vertex(-0.70, 0, 0)
            const left = vertex(-0.38, -0.22, 0), right = vertex(-0.38, 0.22, 0)
            const top = vertex(-0.28, 0, 0.18)
            if (face([tip, left, tail, right], ink.belly, false)) {
                // face() leaves the belly path current; keep its outline and seams inside that face.
                ctx.save()
                ctx.clip()
                ctx.strokeStyle = ink.bellyRim
                ctx.lineWidth = Math.max(1, size * 0.009)
                ctx.stroke()
                ctx.beginPath()
                ctx.moveTo(tail.x, tail.y)
                ctx.lineTo(tip.x, tip.y)
                ctx.moveTo(left.x, left.y)
                ctx.lineTo(right.x, right.y)
                ctx.strokeStyle = ink.bellySeam
                ctx.globalAlpha = undersideLineOpacity
                ctx.lineWidth = Math.max(0.5, size * undersideLineWidth)
                ctx.stroke()
                ctx.restore()
            }

            face([left, tip, top], ink.leftFace, true)
            face([tip, right, top], ink.rightFace, true)
            face([right, tail, top], ink.rightTail, true)
            face([tail, left, top], ink.leftTail, true)

            // The camera is above the ground plane. A guide above that plane tints its axes.
            if (sp >= 0) groundAxes()
            // The floor edge has constant opacity. A gradient normal to it reaches full strength at the tip.
            const dx = rim.x - cx, dy = rim.y - cy
            const tx = tip.x - cx, ty = tip.y - cy
            const floorLength = Math.hypot(dx, dy)
            const nx = -dy / floorLength, ny = dx / floorLength
            const det = dx * ty - dy * tx
            const heightOnScreen = det / floorLength
            if (Math.abs(heightOnScreen) > 0.5) {
                ctx.save()
                clipBehindFaces(origin, (rim.z * ty - tip.z * dy) / det, (dx * tip.z - tx * rim.z) / det)
                const wash = ctx.createLinearGradient(rim.x, rim.y, rim.x + nx * heightOnScreen,
                                                       rim.y + ny * heightOnScreen)
                const color = projectionColor
                wash.addColorStop(0, Qt.rgba(color.r, color.g, color.b, 0.10))
                wash.addColorStop(0.55, Qt.rgba(color.r, color.g, color.b, 0.55))
                wash.addColorStop(1, color)
                ctx.globalAlpha = projectionFillOpacity
                ctx.fillStyle = wash
                ctx.beginPath()
                ctx.moveTo(cx, cy)
                ctx.lineTo(rim.x, rim.y)
                ctx.lineTo(tip.x, tip.y)
                ctx.closePath()
                ctx.fill()
                ctx.restore()
            }
            const guideWidth = Math.max(lightMode ? 1.2 : 0.8, size * 0.0045)
            depthLine(origin, rim, projectionColor, lightMode ? 0.78 : 0.48, guideWidth)
            depthLine(rim, tip, projectionColor, 0.88, guideWidth)
            if (sp < 0) groundAxes()
        } else {
            groundAxes()
        }
        // All geometry is inside the sphere, so the near semicircle is at its front surface.
        equator(true)
        function worldLabel(label, at, color, pixels) {
            ctx.save()
            clipBehindFaces(at, 0, 0)
            textAt(label, at.x, at.y, color, pixels)
            ctx.restore()
        }
        const northPixels = lightMode ? Math.min(size * 0.12, Math.max(9, size * 0.072)) : size * 0.072
        worldLabel("N", project(0, 0.87, 0), ink.north, northPixels)
        // Optional QGC direction cues lie on the same horizontal plane as the cardinal marks.
        if (live) {
            for (const cue of [[homeDeg,"L",ink.text], [courseDeg,"▴",ink.course], [waypointDeg,"◆",ink.waypoint]]) {
                if (!isFinite(cue[0])) continue
                const a = cue[0] * rad
                const at = project(0.69 * Math.sin(a), 0.69 * Math.cos(a), 0)
                worldLabel(cue[1], at, cue[2], size * 0.075)
            }
        }
        // North is twelve o'clock on the fixed bezel, independent of pitch, roll and nose-up view.
        if (hasHeading) {
            ctx.save()
            ctx.translate(cx, cy)
            ctx.rotate(headingDeg * rad)
            ctx.beginPath()
            ctx.moveTo(-size * headingMarkerHalfWidth, -size * 0.480)
            ctx.lineTo(size * headingMarkerHalfWidth, -size * 0.480)
            ctx.lineTo(0, -size * 0.406)
            ctx.closePath()
            ctx.fillStyle = headingMarkerColor
            ctx.fill()
            ctx.beginPath()
            ctx.moveTo(0, -size * 0.474)
            ctx.lineTo(0, -size * 0.428)
            ctx.strokeStyle = ink.markerStripe
            ctx.lineWidth = Math.max(1, size * 0.007)
            ctx.stroke()
            ctx.restore()
        }
        const degrees = hasHeading ? ((Math.round(headingDeg) % 360 + 360) % 360) + "°" : "—"
        const headingPixels = lightMode ? Math.min(size * 0.12, Math.max(10, size * headingTextScale)) : size * headingTextScale
        ctx.font = "bold " + Math.round(headingPixels) + "px sans-serif"
        ctx.textAlign = "right"
        ctx.textBaseline = "top"
        ctx.lineJoin = "round"
        ctx.strokeStyle = ink.textHalo
        ctx.lineWidth = Math.max(1.6, size * 0.013)
        const labelX = cx + size * (headingTextAnchor.x - 0.5)
        const labelY = cy + size * (headingTextAnchor.y - 0.5)
        ctx.strokeText(degrees, labelX, labelY)
        ctx.fillStyle = ink.text
        ctx.fillText(degrees, labelX, labelY)
    }
}
