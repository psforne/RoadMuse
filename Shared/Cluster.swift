import SwiftUI

struct Cluster: View {
    let card: Design
    let date: Date
    let size: CGFloat
    var appearance: CardAppearance = .color

    var tint: Color { appearance.accent(fullColorTint) }

    private var fullColorTint: Color {
        switch card.ink {
        case .butter: return .ember
        case .sky: return Color(rgb: 0x41D9FF)
        default: return card.ink.accent
        }
    }
    var body: some View {
        let s = size
        let c = Calendar.road
        let d = Day(date)
        let h = c.component(.hour, from: date)
        let m = c.component(.minute, from: date)
        let clock = String(format: "%02d:%02d",h,m)
        let day = String(format: "%02d / %02d", d.month,d.day)
        ZStack {
            if card.style == .gt {
                Artwork(name: "gt", pixels: 800, appearance: appearance).frame(width:s,height:s*0.49).offset(y:s*0.045)
                VStack(spacing: 0) {
                    HStack {
                        Text(clock).font(.system(size:s*0.22,weight:.bold,design:.rounded)).monospacedDigit()
                        Spacer(minLength: 2)
                        VStack(alignment:.trailing,spacing:2) {
                            Image(systemName:card.motif.rawValue).foregroundStyle(tint).cardAccent(appearance)
                            Text(day).font(.system(size:s*0.074,weight:.bold,design:.monospaced))
                        }.font(.system(size:s*0.1))
                    }
                    Spacer()
                    HStack(spacing:5) {
                        Rectangle().fill(tint).frame(width:3,height:s*0.09)
                        Text(card.title).font(.system(size:s*0.102,weight:.heavy).italic())
                        Spacer(minLength:0)
                        Text(card.detail).foregroundStyle(tint).font(.system(size:s*0.07,weight:.bold,design:.monospaced))
                    }
                }.padding(s*0.085)
            } else if card.style == .tag {
                if !appearance.removesBackground {
                    LinearGradient(colors: [Color(rgb:0x282D36),.black],startPoint:.topLeading,endPoint:.bottomTrailing)
                }
                VStack(spacing:s*0.07) {
                    HStack {
                        Image(systemName:card.motif.rawValue)
                        Text(card.detail).tracking(1)
                        Spacer(minLength:0)
                    }.font(.system(size:s*0.08,weight:.heavy,design:.monospaced)).foregroundStyle(tint)
                    Text(card.title).font(.system(size:s*0.21,weight:.heavy,design:.monospaced)).fontWidth(.condensed)
                        .frame(width:s*0.78,height:s*0.34)
                        .background(Color.black.opacity(appearance.removesBackground ? 0 : 0.55),in:RoundedRectangle(cornerRadius:s*0.055))
                        .overlay(RoundedRectangle(cornerRadius:s*0.055).stroke(tint,lineWidth:s*0.011))
                    HStack(spacing:s*0.017) {
                        ForEach(0..<26,id: \.self) { i in
                            Rectangle().fill(tint.opacity(i<5 ? 1:0.22)).frame(width:s*0.012,height:s*0.052)
                        }
                    }
                }.padding(s*0.11)
            } else {
                let progress = Double(d.day)/Double(c.range(of:.day,in:.month,for:date)?.count ?? 31)
                if !appearance.removesBackground {
                    RadialGradient(colors:[tint.opacity(0.18),.black],center:.center,startRadius:0,endRadius:s*0.59)
                }
                ForEach(0..<51,id: \.self) { index in
                    Capsule().fill(Double(index)/50 <= progress ? tint : Color.white.opacity(0.24))
                        .cardAccent(appearance)
                        .frame(width:s*0.012,height:s*(index%5 == 0 ? 0.081 : 0.044))
                        .offset(y:-s*0.394).rotationEffect(.degrees(Double(index)*5.4-135))
                }
                VStack(spacing:0) {
                    Image(systemName:card.motif.rawValue).font(.system(size:s*0.1)).foregroundStyle(tint)
                    Text(String(format:"%02d",d.day)).font(.system(size:s*0.32,weight:.heavy,design:.rounded))
                    Text("\(d.month) 月 · "+["周日","周一","周二","周三","周四","周五","周六"][c.component(.weekday,from:date)-1]).font(.system(size:s*0.085,weight:.semibold))
                }
                Text(card.title).font(.system(size:s*0.079,weight:.bold)).foregroundStyle(tint).frame(width:s*0.52).offset(y:s*0.352)
            }
        }.frame(width:s,height:s).foregroundStyle(.white).lineLimit(1).minimumScaleFactor(0.45)
    }
}
