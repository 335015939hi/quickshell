/*
 * Graph.qml
 * vibe-coded chatgpt slop (but it works)
 *
 * USAGE:
 *
 * Graph {
 *     width: 250
 *     height: 100
 *
 *     // Array of data series (Array, Uint16Array, Float32Array, etc.)
 *     // Each series independently fills the entire X-axis.
 *     series: [cpuHistory, gpuHistory]
 *
 *     // One color per series.
 *     fillColors: [Matugen.primary_a, Matugen.secondary_a]
 *     lineColors: [Matugen.primary, Matugen.secondary]
 *
 *     // Y-axis limits (null = automatic).
 *     minValue: 0
 *     maxValue: 100
 *
 *     // Y-axis label formatting:
 *     // displayed = value * labelScale + labelOffset
 *     labelScale: 1
 *     labelOffset: 0
 *     unit: "%"
 *     labelEnabled: true // Show/hide Y-axis tick labels.
 *
 *     // Appearance.
 *     axisColor: Matugen.on_surface
 *     gridLineColor: Matugen.on_surface_a
 *     lineWidth: 1.5
 *     labelFont: Application.font
 *     yTickCount: 4
 * }
 *
 * DATA UPDATES:
 *
 * // Modify existing arrays directly:
 * cpuHistory.copyWithin(0, 1)
 * cpuHistory[cpuHistory.length - 1] = newCpuUsage
 *
 * // Notify the graph that its data changed:
 * graph.refresh()
 *
 * NOTES:
 *
 * - All series share the same Y-axis scale.
 * - Each series has an independent X-axis.
 * - Automatic limits are calculated from all series.
 * - Setting either limit explicitly overrides automatic scaling
 *   for that limit.
 * - fillColors and lineColors correspond to series indices.
 * - In-place data modifications require refresh().
 */
import QtQuick
import qs

Canvas {
    id: root

    // Array of independent data series.
    // Supports Array and typed arrays.
    property var series: []

    // One color per series.
    property var fillColors: [Matugen.primary_a]
    property var lineColors: [Matugen.primary]

    // Axis and grid appearance.
    property color axisColor: Matugen.on_surface
    property color gridLineColor: Matugen.on_surface_a
    property string unit: ""

    // Label transformation.
    property real labelScale: 1
    property real labelOffset: 0
    property bool labelEnabled: true

    // null means automatic.
    property var minValue: null
    property var maxValue: null

    // Appearance.
    property real lineWidth: 1.5
    property font labelFont: Application.font
    property int yTickCount: 4

    // Explicitly repaint after modifying series in place.
    function refresh() {
        requestPaint();
    }

    function formatTick(value) {
        const displayed = value * labelScale + labelOffset;
        const text = Number(displayed.toPrecision(3)).toString();

        if (unit === "%")
            return text + "%";

        return unit.length > 0 ? text + " " + unit : text;
    }

    function getCanvasFont() {
        const size = labelFont.pixelSize > 0 ? labelFont.pixelSize + "px" : labelFont.pointSize > 0 ? labelFont.pointSize + "pt" : "10px";

        const family = labelFont.family.length > 0 ? '"' + labelFont.family.replace(/\\/g, "\\\\").replace(/"/g, '\\"') + '"' : "sans-serif";

        const style = labelFont.italic ? "italic " : "";

        return style + labelFont.weight + " " + size + " " + family;
    }

    onSeriesChanged: requestPaint()
    onFillColorsChanged: requestPaint()
    onLineColorsChanged: requestPaint()
    onAxisColorChanged: requestPaint()
    onGridLineColorChanged: requestPaint()
    onUnitChanged: requestPaint()
    onLabelScaleChanged: requestPaint()
    onLabelOffsetChanged: requestPaint()
    onLabelEnabledChanged: requestPaint()
    onMinValueChanged: requestPaint()
    onMaxValueChanged: requestPaint()
    onLineWidthChanged: requestPaint()
    onLabelFontChanged: requestPaint()
    onYTickCountChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");

        if (!ctx)
            return;
        const w = width;
        const h = height;

        ctx.clearRect(0, 0, w, h);

        if (w <= 0 || h <= 0)
            return;

        // ------------------------------------------------
        // 1. Determine data range.
        // ------------------------------------------------

        let dataMin = Infinity;
        let dataMax = -Infinity;

        const count = series ? series.length : 0;

        for (let s = 0; s < count; s++) {
            const samples = series[s];

            if (!samples || typeof samples.length !== "number")
                continue;
            for (let i = 0; i < samples.length; i++) {
                const value = samples[i];

                if (!Number.isFinite(value))
                    continue;
                if (value < dataMin)
                    dataMin = value;

                if (value > dataMax)
                    dataMax = value;
            }
        }

        const hasData = dataMin !== Infinity;

        const hasMin = minValue !== null && minValue !== undefined && Number.isFinite(Number(minValue));

        const hasMax = maxValue !== null && maxValue !== undefined && Number.isFinite(Number(maxValue));

        let min = hasMin ? Number(minValue) : (hasData ? dataMin : 0);
        let max = hasMax ? Number(maxValue) : (hasData ? dataMax : 1);

        if (!hasData) {
            if (hasMin && !hasMax)
                max = min + 1;
            else if (!hasMin && hasMax)
                min = max - 1;
        }

        if (!(max > min)) {
            const center = (min + max) * 0.5;
            const padding = Math.max(Math.abs(center), 1) * 0.05;

            if (hasMin && !hasMax) {
                max = min + padding;
            } else if (!hasMin && hasMax) {
                min = max - padding;
            } else {
                min = center - padding;
                max = center + padding;
            }
        }

        const range = max - min;

        // ------------------------------------------------
        // 2. Calculate labels and layout.
        // ------------------------------------------------

        const ticks = Math.max(1, Math.min(8, yTickCount | 0));
        const labels = [];
        let labelWidth = 0;

        if (labelEnabled) {
            ctx.font = getCanvasFont();

            for (let i = 0; i <= ticks; i++) {
                const value = max - range * i / ticks;
                const label = formatTick(value);
                labels.push(label);

                labelWidth = Math.max(labelWidth, ctx.measureText(label).width);
            }
        }

        // Keep the plot height unchanged. When labels are enabled, reserve
        // enough horizontal space for them outside the plot on the left.
        const left = labelEnabled ? Math.ceil(labelWidth) + 8 : 2;
        const right = w - 2;
        const top = 2;
        const bottom = h - 2;

        const graphWidth = right - left;
        const graphHeight = bottom - top;

        if (graphWidth <= 1 || graphHeight <= 1)
            return;
        const yScale = graphHeight / range;

        // ------------------------------------------------
        // 3. Draw data.
        // ------------------------------------------------

        ctx.save();

        ctx.beginPath();
        ctx.rect(left, top, graphWidth, graphHeight);
        ctx.clip();

        // 3a. Fill all series first.

        for (let s = 0; s < count; s++) {
            const samples = series[s];

            if (!samples || samples.length < 2)
                continue;
            const color = fillColors ? fillColors[s] : undefined;

            if (color === undefined)
                continue;
            const n = samples.length;
            const xStep = graphWidth / (n - 1);

            ctx.beginPath();

            let segmentOpen = false;
            let lastX = left;

            for (let i = 0; i < n; i++) {
                const value = samples[i];
                const x = left + i * xStep;

                if (!Number.isFinite(value)) {
                    if (segmentOpen) {
                        ctx.lineTo(lastX, bottom);
                        ctx.closePath();
                        segmentOpen = false;
                    }

                    continue;
                }

                const y = bottom - (value - min) * yScale;

                if (!segmentOpen) {
                    ctx.moveTo(x, bottom);
                    ctx.lineTo(x, y);
                    segmentOpen = true;
                } else {
                    ctx.lineTo(x, y);
                }

                lastX = x;
            }

            if (segmentOpen) {
                ctx.lineTo(lastX, bottom);
                ctx.closePath();
            }

            ctx.fillStyle = color;
            ctx.fill();
        }

        // Draw horizontal grid lines at the same Y positions as the tick labels.
        ctx.beginPath();
        for (let i = 0; i <= ticks; i++) {
            const y = top + graphHeight * i / ticks;
            ctx.moveTo(left, y);
            ctx.lineTo(right, y);
        }
        ctx.strokeStyle = gridLineColor;
        ctx.lineWidth = 1;
        ctx.stroke();

        // 3b. Draw all series lines.

        ctx.lineWidth = Math.max(0.1, lineWidth);
        ctx.lineJoin = "round";
        ctx.lineCap = "round";

        for (let s = 0; s < count; s++) {
            const samples = series[s];

            if (!samples || samples.length < 2)
                continue;
            const color = lineColors ? lineColors[s] : undefined;

            if (color === undefined)
                continue;
            const n = samples.length;
            const xStep = graphWidth / (n - 1);

            ctx.beginPath();

            let segmentOpen = false;

            for (let i = 0; i < n; i++) {
                const value = samples[i];

                if (!Number.isFinite(value)) {
                    segmentOpen = false;
                    continue;
                }

                const x = left + i * xStep;
                const y = bottom - (value - min) * yScale;

                if (!segmentOpen) {
                    ctx.moveTo(x, y);
                    segmentOpen = true;
                } else {
                    ctx.lineTo(x, y);
                }
            }

            ctx.strokeStyle = color;
            ctx.stroke();
        }

        ctx.restore();

        // ------------------------------------------------
        // 4. Draw axes and labels.
        // ------------------------------------------------

        ctx.beginPath();

        ctx.moveTo(left, top);
        ctx.lineTo(left, bottom);
        ctx.lineTo(right, bottom);

        ctx.strokeStyle = axisColor;
        ctx.lineWidth = 1;
        ctx.stroke();

        if (labelEnabled) {
            ctx.font = getCanvasFont();
            ctx.fillStyle = axisColor;
            ctx.textAlign = "right";
            ctx.textBaseline = "middle";

            for (let i = 0; i <= ticks; i++) {
                const y = top + graphHeight * i / ticks;

                // Keep labels outside the plot, with a small gap before its Y-axis.
                ctx.textBaseline = i === 0 ? "top" : i === ticks ? "bottom" : "middle";
                ctx.fillText(labels[i], left - 6, y);
            }
        }
    }
}
