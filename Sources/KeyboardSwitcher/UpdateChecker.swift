import AppKit

/// This project has no version numbering — the identity of a build *is* the
/// git commit it was produced from. `Scripts/build_app.sh` stamps that commit
/// (plus the repo it came from) into Info.plist; here we compare it against the
/// tip of the branch on GitHub, and, if we're behind, rebuild from the local
/// clone and relaunch.
enum UpdateChecker {

    struct BuildInfo {
        let commit: String       // full SHA this .app was built from
        let branch: String       // branch it was built from, e.g. "main"
        let repoSlug: String     // "owner/name" on GitHub
        let sourcePath: String   // local clone the build came from
    }

    struct RemoteCommit {
        let sha: String
        let subject: String
        let date: String
    }

    enum CheckError: LocalizedError {
        case notStamped
        case network(String)

        var errorDescription: String? {
            switch self {
            case .notStamped:
                return "This build carries no git stamp — rebuild it with Scripts/build_app.sh."
            case .network(let message):
                return message
            }
        }
    }

    // MARK: - Build identity

    static var buildInfo: BuildInfo? {
        let info = Bundle.main.infoDictionary
        guard let commit = info?["GitCommit"] as? String, !commit.isEmpty,
              let slug = info?["GitHubRepo"] as? String, !slug.isEmpty else { return nil }
        return BuildInfo(
            commit: commit,
            branch: (info?["GitBranch"] as? String) ?? "main",
            repoSlug: slug,
            sourcePath: (info?["SourceRepoPath"] as? String) ?? ""
        )
    }

    static var shortCommit: String {
        guard let commit = buildInfo?.commit else { return "unknown" }
        return String(commit.prefix(7))
    }

    // MARK: - Remote check

    static func fetchLatestCommit(completion: @escaping (Result<(BuildInfo, RemoteCommit), Error>) -> Void) {
        guard let info = buildInfo else {
            completion(.failure(CheckError.notStamped))
            return
        }
        let urlString = "https://api.github.com/repos/\(info.repoSlug)/commits/\(info.branch)"
        guard let url = URL(string: urlString) else {
            completion(.failure(CheckError.network("Bad repository URL: \(urlString)")))
            return
        }

        var request = URLRequest(url: url)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("KeyboardSwitcher", forHTTPHeaderField: "User-Agent")
        request.cachePolicy = .reloadIgnoringLocalCacheData
        request.timeoutInterval = 15

        URLSession.shared.dataTask(with: request) { data, response, error in
            if let error = error {
                completion(.failure(CheckError.network(error.localizedDescription)))
                return
            }
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                completion(.failure(CheckError.network("GitHub replied \(http.statusCode) for \(info.repoSlug).")))
                return
            }
            guard let data = data,
                  let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sha = json["sha"] as? String else {
                completion(.failure(CheckError.network("Unexpected response from GitHub.")))
                return
            }
            let commitNode = json["commit"] as? [String: Any]
            let message = (commitNode?["message"] as? String) ?? ""
            let subject = message.split(separator: "\n").first.map(String.init) ?? ""
            let date = ((commitNode?["author"] as? [String: Any])?["date"] as? String) ?? ""
            completion(.success((info, RemoteCommit(sha: sha, subject: subject, date: date))))
        }.resume()
    }

    // MARK: - Applying the update

    /// True when the sources this build came from are still on disk, i.e. we
    /// can actually rebuild rather than just pointing the user at GitHub.
    static func canSelfUpdate(_ info: BuildInfo) -> Bool {
        guard !info.sourcePath.isEmpty else { return false }
        var isDir: ObjCBool = false
        let script = (info.sourcePath as NSString).appendingPathComponent("Scripts/build_app.sh")
        return FileManager.default.fileExists(atPath: script, isDirectory: &isDir) && !isDir.boolValue
    }

    /// Spawns a detached shell script that waits for us to quit, pulls, rebuilds
    /// and relaunches — then terminates the app. The script has to outlive the
    /// process (the bundle it rebuilds is the one we're running from), so it is
    /// written to a temp file and run with `nohup`.
    static func performUpdate(_ info: BuildInfo) throws {
        let bundlePath = Bundle.main.bundlePath
        let logPath = (NSHomeDirectory() as NSString).appendingPathComponent("Library/Logs/KeyboardSwitcher-update.log")
        let script = """
        #!/bin/bash
        set -uo pipefail
        LOG=\(shellQuote(logPath))
        exec >>"$LOG" 2>&1
        echo "=== update run: $(date) ==="

        REPO=\(shellQuote(info.sourcePath))
        APP=\(shellQuote(bundlePath))
        PID=\(ProcessInfo.processInfo.processIdentifier)

        fail() {
          echo "FAILED: $1"
          /usr/bin/osascript -e "display dialog \\"KeyboardSwitcher update failed: $1

        See $LOG\\" buttons {\\"OK\\"} default button 1 with icon caution with title \\"KeyboardSwitcher\\"" >/dev/null 2>&1
          # Bring the old build back so the user isn't left without the app.
          [ -d "$APP" ] && /usr/bin/open "$APP"
          exit 1
        }

        # Wait for the running app to exit (up to ~10s).
        for _ in $(seq 1 50); do
          kill -0 "$PID" 2>/dev/null || break
          sleep 0.2
        done

        cd "$REPO" || fail "source folder is gone ($REPO)"
        /usr/bin/git -C "$REPO" pull --ff-only || fail "git pull failed (uncommitted local changes?)"
        "$REPO/Scripts/build_app.sh" || fail "build failed"

        BUILT="$REPO/dist/KeyboardSwitcher.app"
        [ -d "$BUILT" ] || fail "build produced no app bundle"
        if [ "$APP" != "$BUILT" ]; then
          /bin/rm -rf "$APP" && /usr/bin/ditto "$BUILT" "$APP" || fail "could not replace $APP"
        fi

        /usr/bin/open "$APP" || fail "could not relaunch"
        echo "=== update done: $(date) ==="
        """

        let scriptPath = (NSTemporaryDirectory() as NSString)
            .appendingPathComponent("keyboardswitcher-update-\(UUID().uuidString).sh")
        try script.write(toFile: scriptPath, atomically: true, encoding: .utf8)
        try FileManager.default.setAttributes([.posixPermissions: 0o755], ofItemAtPath: scriptPath)

        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/nohup")
        process.arguments = ["/bin/bash", scriptPath]
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        try process.run()
    }

    private static func shellQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}
