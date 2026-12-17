import Foundation

public struct Flights {
    public struct Flight {
        public let arrival: Double
        public fileprivate(set) var jumps: [Double] = []
        public fileprivate(set) var final = false
        public var lastLanding: Double { (jumps.last ?? arrival) + 2.4 }
        public var departure: Double {
            jumps.count == 4 || final ? lastLanding + 1.65 : .infinity
        }
    }

    public init() {}
    public private(set) var queue: [Flight] = []
    public private(set) var remaining = 100

    public mutating func update(_ value: Int, at now: Double, fresh: Bool = false) {
        let points = remaining - value
        remaining = value
        if fresh || points < 0 {
            queue.removeAll()
            return
        }
        queue.removeAll { $0.departure <= now }
        guard points > 0 else { return }
        for index in 1...points {
            if queue.last?.jumps.count != 4, var flight = queue.popLast() {
                flight.jumps.append(max(now, flight.jumps.last! + 0.62))
                queue.append(flight)
            } else {
                let arrival = max(now, queue.last?.departure ?? now)
                queue.append(Flight(arrival: arrival, jumps: [arrival + 1.2]))
            }
            if index == points && value == 0 { queue[queue.count-1].final = true }
        }
    }

    public mutating func retire(at time: Double) {
        if let first = queue.first, first.departure <= time {
            queue.removeAll { $0.departure <= time }
        }
    }

    public func current(at time: Double) -> Flight? {
        queue.first { $0.arrival <= time && time < $0.departure }
    }

    public func animating(at time: Double) -> Bool {
        guard let flight = current(at: time) else { return false }
        return time < flight.lastLanding + 1.65
    }

    // Center-based geometry in overlay points, also used by the preview renderer.
    public struct Mark: Encodable {
        public let asset: String
        public let x, y, width, height, alpha, angle: Double
    }

    public func frame(at t: Double, width w: Double, height h: Double, reduced: Bool = false) -> [Mark] {
        // Apply the same half-size scale to sprites, spacing and suspension lines.
        // Double the scene bounds first so the flight still spans the display.
        scene(at: t, width: w*2, height: h*2, reduced: reduced).map {
            Mark(asset: $0.asset, x: $0.x/2, y: $0.y/2,
                 width: $0.width/2, height: $0.height/2, alpha: $0.alpha, angle: $0.angle)
        }
    }

    private func scene(at t: Double, width w: Double, height h: Double, reduced: Bool) -> [Mark] {
        var marks = [Mark]()
        func draw(_ name: String, _ x: Double, _ y: Double, _ width: Double, _ height: Double,
                  _ alpha: Double = 1, _ angle: Double = 0) {
            if alpha > 0 && width > 0 && height > 0 {
                marks.append(Mark(asset: name,x: x,y: y,width: width,height: height,alpha: min(1,alpha),angle: angle))
            }
        }
        func unit(_ x: Double) -> Double { min(1,max(0,x)) }
        func line(_ x: Double, _ y: Double, _ u: Double, _ v: Double, _ a: Double) {
            draw("line",(x+u)/2,(y+v)/2,hypot(u-x,v-y),3,a,atan2(v-y,u-x))
        }
        let center = w-265
        let floor = h-56
        guard let f = current(at: t) else {
            if remaining == 0 {
                for i in 0..<4 { draw("dot"+String(i),center+100*(Double(i)-1.5),floor,84,84) }
            }
            return marks
        }
        let elapsed = t-f.arrival
        let celebration = t-f.lastLanding
        let leaving = f.departure.isFinite
        let exit = leaving ? unit((celebration-0.52)/1.13) : 0
        let entry = 1-pow(1-unit(elapsed/1.2),2)
        let cruise = 36*sin((elapsed-1.2)*0.7)
        let planeX = reduced ? center : -120+(center+120)*entry+cruise+(w-center+200)*exit*exit
        let planeY = reduced ? 177 : 177+7*sin(t*2)
        if !reduced || exit == 0 {
            draw("plane",planeX,planeY,216,102)
            let blade = reduced ? 54 : 64*abs(cos(t*22))
            draw("line",planeX+97,planeY+7,6,blade)
        }
        for i in 0..<4 {
            let offset = (Double(i)-1.5)*100
            let target = center+offset
            guard i < f.jumps.count && t >= f.jumps[i] else {
                if f.final && celebration >= 0 { draw("dot"+String(i),target,floor,84,84,unit(celebration*4)) }
                continue
            }
            let age = t-f.jumps[i]
            let landed = age-2.4
            let glide = unit((age-0.72)/1.68)
            let drop = age < 0.72 ? 0.31*pow(age/0.72,2) : 0.31+0.69*glide
            let startX = center+36*sin((f.jumps[i]-f.arrival-1.2)*0.7)
            let progress = unit(age/1.25)
            let sway = sin(glide*2*Double.pi)*12
            let x = reduced ? target : startX+(target-startX)*progress+sway
            let fade = f.final || reduced ? 1 : 1-unit((exit-0.5)*2)
            var y = reduced ? floor : 212+(floor-212)*drop
            var tilt = 0.0
            if !reduced {
                if age < 0.72 {
                    for j in -1...1 { draw("line",x+Double(j)*21,y-57,4,j == 0 ? 46 : 24,unit(age*5)) }
                    tilt = 0.24*sin(age*7)
                }
                let open = unit((age-0.68)*4.5)*(1-unit(landed*3))
                if open > 0 {
                    for sign in [-1.0,1.0] {
                        line(x+sign*17,y-20,x+sign*55*open,y-105*open,open)
                    }
                    draw("wing",x,y-137*open,144*open,72*open,open)
                }
                if landed >= 0 {
                    y += 2*sin(t*2+Double(i))
                    for jump in f.jumps {
                        let beat = unit((t-jump-2.4)/0.38)
                        y -= 13*sin(beat*Double.pi)
                    }
                    if leaving && celebration > 0 && celebration < 1.4 {
                        tilt = sin(celebration*14)*0.21
                        y -= abs(sin(celebration*7))*16
                    }
                    let pulse = unit(landed*1.5)
                    draw("ring",target,floor+35,80+70*pulse,16+12*pulse,1-pulse)
                    for j in -1...1 {
                        draw("star",target+Double(j)*55,floor-60-55*pulse+Double(abs(j))*16,16,16,1-pulse)
                    }
                }
            }
            draw("dot"+String(i),x,y,84,84,fade,tilt)
            if landed >= 0 && landed < 0.61 {
                draw("caption",center-265,floor-28-(reduced ? 0 : 42*landed),96,43.2,unit((0.61-landed)*6))
            }
        }
        return marks
    }
}
