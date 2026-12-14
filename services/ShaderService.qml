pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int idle: 0
    readonly property int compiling: 1
    readonly property int ready: 2
    readonly property int failed: 3

    readonly property var shaderNames: [
        "circular-reveal",
        "noise-dissolve",
        "vertical-blinds",
        "ripple",
        "pixel-dissolve",
        "diagonal-wipe",
        "swirl",
        "checkerboard",
        "diamond-iris",
        "starburst",
        "horizontal-blinds",
        "luma-reveal",
        "center-horizontal",
        "center-vertical",
        "random-tiles",
        "matugen-ribbon",
        "aurora-curtain",
        "hex-mosaic",
        "ink-bloom",
        "radial-flare",
        "tile-cascade",
        "liquid-wave",
        "scanline-sweep",
        "prism-sweep",
        "starfield",
        "burn",
        "paper-tear",
        "honeycomb",
        "dust",
        "dream",
        "lens",
        "kaleidoscope",
        "rgb-split",
        "watercolor",
        "speed-lines",
        "flip-tiles",
        "petals",
        "shatter",
        "smoke-dissolve",
        "particle-swarm",
        "topographic-reveal",
        "frost-melt"
    ]

    property int status: idle
    property int activeEffect: -1
    property int compilingEffect: -1
    property var pendingEffects: []
    property string errorString: ""
    property string compiler: "qsb"
    property var compiledShaders: ({})
    property url compiledUrl: ""

    readonly property string shaderDirectory: Quickshell.shellDir + "/shaders/wallpaper"
    readonly property string cacheDirectory: Quickshell.cacheDir + "/shaders/wallpaper"

    signal compilationFinished(int effectId, bool success)

    function sourcePath(effectId) {
        return shaderDirectory + "/" + shaderNames[effectId] + ".frag";
    }

    function outputPath(effectId) {
        return cacheDirectory + "/" + shaderNames[effectId] + ".frag.qsb";
    }

    function ensureTransition(effectId) {
        if (effectId < 0 || effectId >= shaderNames.length)
            return false;

        activeEffect = effectId;

        const cachedUrl = compiledShaders[shaderNames[effectId]];
        if (cachedUrl) {
            compiledUrl = cachedUrl;
            if (compilingEffect < 0 && pendingEffects.length === 0)
                status = ready;
            return true;
        }

        if (compilingEffect === effectId || pendingEffects.indexOf(effectId) !== -1)
            return false;

        if (compilingEffect >= 0) {
            pendingEffects = pendingEffects.concat([effectId]);
            return false;
        }

        compileEffect(effectId);
        return false;
    }

    function compileEffect(effectId) {
        compilingEffect = effectId;
        activeEffect = effectId;
        errorString = "";
        status = compiling;
        compileProcess.command = [
            "/bin/sh", "-c",
            'src="$1"; out="$2"; compiler="$3"; mkdir -p "$(dirname "$out")" || exit $?; if [ ! -s "$out" ] || [ "$src" -nt "$out" ]; then "$compiler" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$out" "$src"; else exit 0; fi',
            "shader-compile", sourcePath(effectId), outputPath(effectId), compiler
        ];
        compileProcess.running = true;
    }

    function compileNext() {
        if (compilingEffect >= 0 || pendingEffects.length === 0)
            return;

        const next = pendingEffects[0];
        pendingEffects = pendingEffects.slice(1);
        compileEffect(next);
    }

    Process {
        id: compileProcess
        stdout: StdioCollector { id: compilerOutput }
        stderr: StdioCollector { id: compilerError }

        onExited: function(exitCode, exitStatus) {
            const finishedEffect = root.compilingEffect;
            root.compilingEffect = -1;

            const success = exitCode === 0;
            if (success) {
                const name = root.shaderNames[finishedEffect];
                const url = "file://" + root.outputPath(finishedEffect);
                const cache = Object.assign({}, root.compiledShaders);
                cache[name] = url;
                root.compiledShaders = cache;

                if (root.activeEffect === finishedEffect)
                    root.compiledUrl = url;

                root.errorString = "";
            } else {
                root.errorString = compilerError.text.trim()
                    || compilerOutput.text.trim()
                    || "qsb exited with code " + exitCode;
                console.error("Wallpaper shader compilation failed:", root.errorString);
            }

            // Notify waiters before starting another queued compilation.
            root.compilationFinished(finishedEffect, success);
            root.status = success ? root.ready : root.failed;
            root.compileNext();
        }
    }

    IpcHandler {
        target: "shaders"
        function compileWallpaperTransitions(): void {
            root.ensureTransition(0);
        }
        function compileWallpaperTransition(effectId: int): void {
            root.ensureTransition(effectId);
        }
        function getWallpaperShaderStatus(): int {
            return root.status;
        }
    }
}
