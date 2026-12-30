// shaders.swift FOLDER : compiles every *.metal in FOLDER the way Qt does while running
import Foundation
import Metal
let device = MTLCreateSystemDefaultDevice()!
var bad = 0
for file in try! FileManager.default.contentsOfDirectory(atPath: CommandLine.arguments[1]).sorted() where file.hasSuffix(".metal") {
    do {
        let library = try device.makeLibrary(source: String(contentsOfFile: CommandLine.arguments[1] + "/" + file, encoding: .utf8), options: nil)
        print("ok  ", file, library.functionNames)
    } catch {
        print("BAD ", file, error)
        bad = 1
    }
}
exit(Int32(bad))
