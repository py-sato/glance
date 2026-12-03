import CoreML
import CoreVideo
import Foundation

func load(_ path: String, _ units: MLComputeUnits) throws -> MLModel {
    let compiled = try MLModel.compileModel(at: URL(fileURLWithPath: path))
    let cfg = MLModelConfiguration(); cfg.computeUnits = units
    return try MLModel(contentsOf: compiled, configuration: cfg)
}
func buffer(seed: Int) -> CVPixelBuffer {
    var pb: CVPixelBuffer?
    CVPixelBufferCreate(nil, 112, 112, kCVPixelFormatType_32BGRA, [kCVPixelBufferIOSurfacePropertiesKey as String: [:]] as CFDictionary, &pb)
    CVPixelBufferLockBaseAddress(pb!, [])
    let p = CVPixelBufferGetBaseAddress(pb!)!.assumingMemoryBound(to: UInt8.self)
    let bpr = CVPixelBufferGetBytesPerRow(pb!)
    var s = UInt64(seed &* 2654435761 &+ 1)
    for y in 0..<112 { for x in 0..<112 { for c in 0..<4 {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        // smooth-ish gradient + noise so it's image-like
        let v = (x * 2 + y + c * 40 + Int(s >> 59)) % 256
        p[y * bpr + x * 4 + c] = c == 3 ? 255 : UInt8(v)
    }}}
    CVPixelBufferUnlockBaseAddress(pb!, [])
    return pb!
}
func emb(_ m: MLModel, _ pb: CVPixelBuffer) throws -> [Float] {
    let out = try m.prediction(from: MLDictionaryFeatureProvider(dictionary: ["input_image": MLFeatureValue(pixelBuffer: pb)]))
    guard let a = out.featureValue(for: "embedding")?.multiArrayValue else { throw NSError(domain: "no embedding", code: 1) }
    var v = (0..<a.count).map { Float(truncating: a[$0]) }
    let n = sqrt(v.reduce(0) { $0 + $1 * $1 }); v = v.map { $0 / n }
    return v
}
let args = CommandLine.arguments
for units in [MLComputeUnits.cpuOnly, .all] {
    print("== computeUnits \(units.rawValue)")
    let a = try load(args[1], units), b = try load(args[2], units)
    print("ported description:", b.modelDescription.inputDescriptionsByName.keys.sorted(), b.modelDescription.outputDescriptionsByName.keys.sorted())
    for seed in 0..<3 {
        let pb = buffer(seed: seed)
        let ea = try emb(a, pb), eb = try emb(b, pb)
        let cos = zip(ea, eb).reduce(0) { $0 + $1.0 * $1.1 }
        print("seed \(seed): cosine(original, ported) = \(cos)  nan=\(eb.contains { $0.isNaN })")
    }
}
