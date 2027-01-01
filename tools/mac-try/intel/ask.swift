// 게임도 고도도 없이, 이 맥의 그래픽 장치에 직접 묻는다. 고도가 꺼진 바로 그 부탁(argument encoder)만 해 본다.
import Metal
setbuf(stdout, nil)
guard let d = MTLCreateSystemDefaultDevice() else { print("Metal 장치 없음"); exit(2) }
print("장치:", d.name, "| 저전력:", d.isLowPower, "| 화면 없음:", d.isHeadless, "| 클래스:", type(of: d))
let all: [(String, MTLGPUFamily)] = [("apple4", .apple4), ("apple5", .apple5), ("apple6", .apple6), ("apple7", .apple7), ("mac2", .mac2), ("common3", .common3), ("metal3", .metal3)]
print("기능 묶음:", all.filter { d.supportsFamily($0.1) }.map { $0.0 })
print("argument buffer 단계:", d.argumentBuffersSupport == .tier2 ? 2 : 1, "| 읽고 쓰는 그림 단계:", d.readWriteTextureSupport.rawValue)
let src = "#include <metal_stdlib>\nusing namespace metal; kernel void k(texture2d<uint, access::read_write> t [[texture(0)]], uint2 p [[thread_position_in_grid]]) { t.atomic_fetch_add(p, 1); }"
let o = MTLCompileOptions(); o.languageVersion = .version3_1
do { let l = try d.makeLibrary(source: src, options: o); _ = try d.makeComputePipelineState(function: l.makeFunction(name: "k")!); print("atomic 그림 셰이더: 됨") } catch { print("atomic 그림 셰이더: 안 됨:", "\(error)".prefix(300)) }
let t = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .r32Uint, width: 8, height: 8, mipmapped: false); t.usage = [.shaderRead, .shaderWrite]; t.storageMode = .private
print("R32_UINT 그림:", d.makeTexture(descriptor: t) != nil)
let a = MTLArgumentDescriptor(); a.index = 0; a.dataType = .pointer; a.access = .readOnly
print("argument encoder를 부탁한다")
let e = d.makeArgumentEncoder(arguments: [a]); print("argument encoder:", e != nil, e?.encodedLength ?? 0)
