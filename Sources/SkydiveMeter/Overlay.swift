import SwiftUI

struct Overlay: View {
    @ObservedObject var m: Meter

    var body: some View {
        GeometryReader { g in
            let scale = max(0.01,min(g.size.width/1560,g.size.height/940))
            Dots(m: m, w: g.size.width/scale, h: g.size.height/scale)
                .clipped()
                .scaleEffect(scale,anchor: .topLeading)
                .animation(.easeOut(duration: 0.15), value: m.idle)
        }
    }
}

private let artwork = NSCache<NSString, NSImage>()
private let resources = Bundle.main.url(forResource: "SkydiveMeter_SkydiveMeter", withExtension: "bundle")
    .flatMap { Bundle(url: $0) } ?? Bundle.module

func art(_ name: String) -> NSImage {
    if let cached = artwork.object(forKey: name as NSString) { return cached }
    let image = NSImage(contentsOf: resources.url(forResource: name, withExtension: "png")!)!
    artwork.setObject(image, forKey: name as NSString)
    return image
}
