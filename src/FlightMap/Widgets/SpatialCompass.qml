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

    onHeadingDegChanged: requestPaint()
    onPitchDegChanged: requestPaint()
    onRollDegChanged: requestPaint()
    onValidChanged: requestPaint()
    onNoseUpChanged: requestPaint()
    onHomeDegChanged: requestPaint()
    onWaypointDegChanged: requestPaint()
    onCourseDegChanged: requestPaint()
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
            for (const direction of [[1, 0], [-1, 0], [0, -1]]) {
                const e = direction[0], n = direction[1]
                const edge = project(e, n, 0)
                if ((edge.z >= 0) !== front) continue
                const inner = project(e * 0.83, n * 0.83, 0)
                ctx.moveTo(inner.x, inner.y)
                ctx.lineTo(edge.x, edge.y)
            }
            ctx.strokeStyle = front ? "#90a0af" : "#586a7a"
            ctx.lineWidth = Math.max(0.65, size * 0.0035)
            ctx.stroke()
        }
        ctx.beginPath()
        ctx.arc(cx, cy, r, 0, Math.PI * 2)
        ctx.fillStyle = "#182330"
        ctx.fill()
        ctx.strokeStyle = "#95a6b6"
        ctx.lineWidth = Math.max(1, size * 0.008)
        ctx.stroke()
        equator(false)
        equator(true)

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
            function face(points, color) {
                const a = points[0], b = points[1], c = points[2]
                // The convex solid has no overlapping front faces under orthographic projection.
                if ((b.x-a.x)*(c.y-a.y) - (b.y-a.y)*(c.x-a.x) <= 0) return false
                ctx.beginPath()
                ctx.moveTo(a.x, a.y)
                for (let i = 1; i < points.length; ++i) ctx.lineTo(points[i].x, points[i].y)
                ctx.closePath()
                ctx.fillStyle = color
                ctx.fill()
                return true
            }
            const tip = vertex(0.88, 0, 0)
            const tail = vertex(-0.70, 0, 0)
            const left = vertex(-0.38, -0.22, 0), right = vertex(-0.38, 0.22, 0)
            const top = vertex(-0.28, 0, 0.18)
            const baseVisible = face([tip, left, tail, right], "#c19879")
            const frontLeft = face([left, tip, top], "#edf4fa")
            const frontRight = face([tip, right, top], "#bed5e5")
            const rearRight = face([right, tail, top], "#8ba5b9")
            const rearLeft = face([tail, left, top], "#a9bdca")

            // An edge shared by two visible faces is a crease; one visible face marks the silhouette.
            const edges = [
                [tip, left, baseVisible, frontLeft], [left, tail, baseVisible, rearLeft],
                [tail, right, baseVisible, rearRight], [right, tip, baseVisible, frontRight],
                [top, tip, frontLeft, frontRight], [top, right, frontRight, rearRight],
                [top, tail, rearRight, rearLeft], [top, left, rearLeft, frontLeft]
            ]
            ctx.lineCap = "round"
            ctx.lineWidth = Math.max(0.8, size * 0.0055)
            for (const silhouette of [false, true]) {
                ctx.beginPath()
                for (const [start, end, sideA, sideB] of edges) {
                    if (!sideA && !sideB) continue
                    if ((sideA !== sideB) !== silhouette) continue
                    ctx.moveTo(start.x, start.y)
                    ctx.lineTo(end.x, end.y)
                }
                ctx.strokeStyle = silhouette ? "#eff6ff" : "#4d6578"
                ctx.stroke()
            }
        }
        const north = project(0, 0.87, 0)
        textAt("N", north.x, north.y, "#f5f7fa", size * 0.072)
        // Optional QGC direction cues lie on the same horizontal plane as the cardinal marks.
        if (live) {
            for (const cue of [[homeDeg,"L","#ffffff"], [courseDeg,"▴","#68cfff"], [waypointDeg,"◆","#6ee3ab"]]) {
                if (!isFinite(cue[0])) continue
                const a = cue[0] * rad
                const at = project(0.69 * Math.sin(a), 0.69 * Math.cos(a), 0)
                textAt(cue[1], at.x, at.y, cue[2], size * 0.075)
            }
        }
        // The lower pointer reads heading clockwise from north, independent of pitch, roll and nose-up view.
        const readoutY = cy + r * 0.80
        if (hasHeading) {
            ctx.save()
            ctx.translate(cx, readoutY)
            ctx.rotate(headingDeg * rad)
            ctx.beginPath()
            ctx.moveTo(0, -size * 0.132)
            ctx.lineTo(size * 0.060, -size * 0.030)
            ctx.lineTo(size * 0.022, -size * 0.040)
            ctx.lineTo(size * 0.022, size * 0.071)
            ctx.lineTo(-size * 0.022, size * 0.071)
            ctx.lineTo(-size * 0.022, -size * 0.040)
            ctx.lineTo(-size * 0.060, -size * 0.030)
            ctx.closePath()
            ctx.fillStyle = "#65adcb"
            ctx.fill()
            ctx.restore()
        }
        const degrees = hasHeading ? ((Math.round(headingDeg) % 360 + 360) % 360) + "°" : "—"
        ctx.font = "bold " + Math.round(size * 0.080) + "px sans-serif"
        ctx.textAlign = "center"
        ctx.textBaseline = "middle"
        ctx.lineJoin = "round"
        ctx.strokeStyle = "#14202b"
        ctx.lineWidth = Math.max(1.6, size * 0.013)
        ctx.strokeText(degrees, cx, readoutY)
        ctx.fillStyle = "#ffffff"
        ctx.fillText(degrees, cx, readoutY)
    }
}
