/// Finds adapters left running by an app that was killed outright.
public enum AdapterOrphans {
    /// The pids in `ps -axo pid=,ppid=,command=` output that are long-running (`stream`)
    /// adapters of `script` whose parent is launchd (pid 1). A child of a running app has
    /// that app as parent, so it is never listed, even when it started a moment ago.
    public static func pids(inProcessList list: String, runningScript script: String) -> [Int32] {
        list.split(separator: "\n").compactMap { row in
            let parts = row.split(separator: " ", maxSplits: 2, omittingEmptySubsequences: true)
            guard parts.count == 3, parts[1] == "1", parts[2].contains(script),
                  parts[2].contains(" stream") else { return nil }
            return Int32(parts[0])
        }
    }
}
