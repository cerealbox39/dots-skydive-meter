import SwiftUI
import Quota

struct Dots: View {
    @ObservedObject var m: Meter
    let w: CGFloat
    let h: CGFloat
    private let sky = Color(red: 0, green: 0.68, blue: 1)

    var body: some View {
        let flights = m.flights
        let reduced = m.reduce
        TimelineView(.animation(minimumInterval: reduced ? 0.1 : 1.0/30,
                                paused: flights.queue.isEmpty)) { clock in
            let time = clock.date.timeIntervalSinceReferenceDate
            let active = flights.animating(at: time)
            ZStack(alignment: .topTrailing) {
                Canvas { context, size in
                    for mark in flights.frame(at: time,width: size.width,height: size.height,reduced: reduced) {
                        render(mark, in: context)
                    }
                }
                rail.padding(14)
            }
            .opacity(m.pulse && m.idle && !active ? 0 : 1)
            .animation(.easeOut(duration: 0.15), value: active)
        }.frame(width: w,height: h)
    }

    private var rail: some View {
        VStack(spacing: 5) {
            HStack(spacing: 3) {
                Text("\(m.left)% remaining").font(.system(size: 11,weight: .bold))
                Spacer(minLength: 1)
                Text("\(100-m.left)% used").font(.system(size: 10)).foregroundStyle(.white.opacity(0.88))
            }
            GeometryReader { g in
                let split = g.size.width * CGFloat(100-m.left) / 100
                ZStack(alignment: .leading) {
                    Rectangle().fill(.white.opacity(0.42))
                    Rectangle().fill(LinearGradient(colors: [.cyan, sky], startPoint: .top, endPoint: .bottom)).offset(x: split)
                    Rectangle().fill(.white).frame(width: 1).offset(x: split-0.5)
                }.clipShape(Capsule())
            }.frame(height: 4)
        }
        .monospacedDigit().foregroundStyle(.white)
        .lineLimit(1).minimumScaleFactor(0.85)
        .frame(width: 156).padding(.horizontal, 10).padding(.vertical, 8)
        .modifier(QuotaGlass())
        .environment(\.colorScheme, .dark)
        .shadow(color: .black.opacity(0.22), radius: 5, y: 2)
    }

    private func render(_ mark: Flights.Mark, in context: GraphicsContext) {
        var ctx = context
        ctx.translateBy(x: mark.x,y: mark.y)
        ctx.rotate(by: .radians(mark.angle))
        ctx.opacity = mark.alpha
        let rect = CGRect(x: -mark.width/2,y: -mark.height/2,width: mark.width,height: mark.height)
        switch mark.asset {
        case "line":
            ctx.fill(Path(rect),with: .color(.white))
        case "ring":
            ctx.stroke(Path(ellipseIn: rect),with: .color(sky),lineWidth: 2)
        case "star":
            ctx.fill(Path(rect.insetBy(dx: 3,dy: 0)),with: .color(.cyan))
            ctx.fill(Path(rect.insetBy(dx: 0,dy: 3)),with: .color(.cyan))
        default:
            let sprite = Image(nsImage: art(mark.asset+"_k")).interpolation(.high)
            ctx.draw(sprite,in: rect)
        }
    }
}

private struct QuotaGlass: ViewModifier {
    private let shape = RoundedRectangle(cornerRadius: 13, style: .continuous)

    @ViewBuilder func body(content: Content) -> some View {
        #if compiler(>=6.2)
        if #available(macOS 26.0, *) {
            content.glassEffect(.regular.tint(.black.opacity(0.18)), in: shape)
        } else {
            frosted(content)
        }
        #else
        frosted(content)
        #endif
    }

    private func frosted(_ content: Content) -> some View {
        content
            .background(.ultraThinMaterial, in: shape)
            .background(.black.opacity(0.38), in: shape)
            .overlay(shape.strokeBorder(
                LinearGradient(colors: [.white.opacity(0.55), .white.opacity(0.09), .white.opacity(0.26)],
                               startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 0.8))
    }
}
