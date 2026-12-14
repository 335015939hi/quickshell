pragma Singleton

import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property int idle: 0
    readonly property int compiling: 1
    readonly property int ready: 2
    readonly property int failed: 3

    // The service is intentionally generic: callers provide a unique key and
    // the source path. Shader-specific names and locations belong to callers.
    property int status: idle
    property string compiler: "qsb"
    property string compilingKey: ""
    property var pendingCompilations: []
    property var shaderStatuses: ({})
    property var compiledShaders: ({})
    property string errorString: ""

    readonly property string cacheDirectory: Quickshell.cacheDir + "/shaders"

    signal compilationFinished(string shaderKey, bool success)

    function outputPath(shaderKey: string): string {
        return cacheDirectory + "/" + shaderKey + ".qsb";
    }

    function shaderStatus(shaderKey: string): int {
        const value = shaderStatuses[shaderKey];
        return value === undefined ? idle : value;
    }

    function isCompiled(shaderKey: string): bool {
        return !!compiledShaders[shaderKey];
    }

    function ensureCompiled(shaderKey: string, sourcePath: string): bool {
        // Keys are also cache filenames, so restrict them to safe filename
        // characters. Callers can namespace keys with hyphens or underscores.
        if (typeof shaderKey !== "string" || !/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(shaderKey) || typeof sourcePath !== "string" || sourcePath.length === 0) {
            console.warn("ShaderService: ensureCompiled requires a safe key and source path");
            return false;
        }

        // Always ask the compiler wrapper to check source/output timestamps.
        // A shader may already be cached in memory while its .frag file has
        // changed during a Quickshell configuration reload. Returning true
        // here would keep using the stale .qsb indefinitely.
        if (compilingKey === shaderKey || pendingCompilations.some(job => job.key === shaderKey))
            return false;

        const statuses = Object.assign({}, shaderStatuses);
        statuses[shaderKey] = compiling;
        shaderStatuses = statuses;

        pendingCompilations = pendingCompilations.concat([
            {
                key: shaderKey,
                sourcePath: sourcePath
            }
        ]);

        compileNext();
        return false;
    }

    function compileNext(): void {
        if (compilingKey !== "" || pendingCompilations.length === 0)
            return;

        const job = pendingCompilations[0];
        pendingCompilations = pendingCompilations.slice(1);
        compileShader(job);
    }

    function compileShader(job): void {
        compilingKey = job.key;
        status = compiling;
        errorString = "";

        compileProcess.command = ["/bin/sh", "-c", 'src="$1"; out="$2"; compiler="$3"; mkdir -p "$(dirname "$out")" || exit $?; if [ ! -s "$out" ] || [ "$src" -nt "$out" ]; then "$compiler" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$out" "$src"; else exit 0; fi', "shader-compile", job.sourcePath, outputPath(job.key), compiler];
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

        onExited: function (exitCode, exitStatus) {
            const finishedKey = root.compilingKey;
            root.compilingKey = "";

            const success = exitCode === 0;
            const statuses = Object.assign({}, root.shaderStatuses);
            statuses[finishedKey] = success ? root.ready : root.failed;
            root.shaderStatuses = statuses;

            if (success) {
                const cache = Object.assign({}, root.compiledShaders);
                cache[finishedKey] = "file://" + root.outputPath(finishedKey);
                root.compiledShaders = cache;
                root.errorString = "";
            } else {
                root.errorString = compilerError.text.trim() || compilerOutput.text.trim() || "qsb exited with code " + exitCode;
                console.error("Shader compilation failed (" + finishedKey + "):", root.errorString);
            }

            root.status = success ? root.ready : root.failed;
            root.compilationFinished(finishedKey, success);
            root.compileNext();
        }
    }

    IpcHandler {
        target: "shaders"

        function compile(key: string, sourcePath: string): void {
            root.ensureCompiled(key, sourcePath);
        }

        function getStatus(key: string): int {
            return root.shaderStatus(key);
        }
    }
}
