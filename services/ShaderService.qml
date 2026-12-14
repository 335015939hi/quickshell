pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int idle: 0
    readonly property int compiling: 1
    readonly property int ready: 2
    readonly property int failed: 3

    property int status: idle
    property string errorString: ""
    property string compiler: "qsb"

    readonly property string sourcePath: Quickshell.shellDir + "/shaders/wallpaper_transition.frag"
    readonly property string outputPath: Quickshell.cacheDir + "/shaders/wallpaper_transition.frag.qsb"
    property url compiledUrl: ""

    signal compilationFinished(bool success)

    function ensureWallpaperTransitions() {
        if (status === compiling || status === ready)
            return;

        errorString = "";
        status = compiling;
        compileProcess.command = [
            "/bin/sh",
            "-c",
            'src="$1"; out="$2"; compiler="$3"; mkdir -p "$(dirname "$out")" || exit $?; if [ ! -s "$out" ] || [ "$src" -nt "$out" ]; then "$compiler" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$out" "$src"; else exit 0; fi',
            "shader-compile",
            sourcePath,
            outputPath,
            compiler
        ];
        compileProcess.running = true;
    }

    Process {
        id: compileProcess

        stdout: StdioCollector {
            id: compilerOutput
        }

        stderr: StdioCollector {
            id: compilerError
        }

        onExited: function(exitCode, exitStatus) {
            if (exitCode === 0) {
                root.compiledUrl = "file://" + root.outputPath;
                root.status = root.ready;
                root.errorString = "";
                root.compilationFinished(true);
            } else {
                root.status = root.failed;
                root.errorString = compilerError.text.trim()
                    || compilerOutput.text.trim()
                    || "qsb exited with code " + exitCode;
                console.error("Wallpaper shader compilation failed:", root.errorString);
                root.compilationFinished(false);
            }
        }
    }

    IpcHandler {
        target: "shaders"

        function compileWallpaperTransitions(): void {
            root.ensureWallpaperTransitions();
        }

        function getWallpaperShaderStatus(): int {
            return root.status;
        }
    }
}
