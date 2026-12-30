// look.swift PID : the windows of the room with level and place, and the middle of the record
import CoreGraphics
let pid = Int(CommandLine.arguments[1])!
let all = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as! [[String: Any]]
for window in all {
    let place = window[kCGWindowBounds as String] as! [String: Double]
    let level = window[kCGWindowLayer as String] as! Int
    guard window[kCGWindowOwnerPID as String] as! Int == pid || level < 0 else { continue }
    print(window[kCGWindowOwnerName as String] ?? "?", level, place["X"]!, place["Y"]!, place["Width"]!, place["Height"]!)
}
let mine = all.filter { $0[kCGWindowOwnerPID as String] as! Int == pid }.map { ($0[kCGWindowLayer as String] as! Int, $0[kCGWindowBounds as String] as! [String: Double]) }
if let floor = mine.map({ $0.0 }).min(), let record = mine.filter({ $0.0 > floor }).max(by: { $0.1["Width"]! * $0.1["Height"]! < $1.1["Width"]! * $1.1["Height"]! }) {
    print("record", record.1["X"]! + record.1["Width"]! / 2, record.1["Y"]! + record.1["Height"]! / 2)
}
