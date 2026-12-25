import SwiftUI

extension Design {
    var background: Color {
        if let illustration = style.illustration { return illustration.theme.canvas }
        switch style {
        case .gt, .dial, .tag: return .black
        case .plate: return Color(rgb: 0x263C45)
        case .coast, .summit, .photo: return .night
        default: return ink.color
        }
    }
}

/// All coordinates scale from the smaller dimension, including in a vehicle's widget stack.
struct CardFace: View {
    let design: Design
    var photo: CGImage? = nil
    var date: Date = .now
    var drawBackground = true
    var appearance: CardAppearance = .color
    var live = true

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            ZStack {
                if drawBackground && !appearance.removesBackground { design.background }
                if live && design.purpose == .clock {
                    TimelineView(.everyMinute) { context in face(size, date: context.date) }
                } else {
                    face(size, date: date)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
            .clipped()
            .minimumScaleFactor(0.45)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityTitle)
    }

    @ViewBuilder
    private func face(_ size: CGFloat, date: Date) -> some View {
        switch design.style {
        case .pulse, .orbit, .berry, .cloud, .desert, .diner:
            if let illustration = design.style.illustration {
                IllustratedFace(illustration: illustration, design: design, date: date, size: size, appearance: appearance)
            }
        case .gt, .dial, .tag:
            Cluster(card: design, date: date, size: size, appearance: appearance)
        case .coast, .summit, .photo:
            if appearance.isMonochrome {
                adaptedScenic(size)
            } else {
                scenic(size)
            }
        case .plate:
            plate(size)
        case .calendar, .countdown:
            dateCard(size)
        case .message:
            message(size)
        }
    }

    private var accessibilityTitle: String {
        if design.purpose == .clock { return design.title + " " + date.formatted(date: .abbreviated,time: .shortened) }
        if design.purpose == .calendar { return "\(Day(date).short) \(weekday) \(design.title)" }
        if design.purpose == .countdown {
            let n = design.day.days(from: date)
            return "\(design.title) \(n == 0 ? "今天" : (n > 0 ? "还有" : "已过") + "\(abs(n)) 天")"
        }
        return design.showText ? "\(design.name) \(design.detail)" : design.style.label
    }

    private var weekday: String {
        ["周日","周一","周二","周三","周四","周五","周六"][Calendar.road.component(.weekday, from: date) - 1]
    }
    private var textColor: Color { appearance.removesBackground ? .white : design.ink.foreground }
    private var glyphColor: Color { appearance.removesBackground ? appearance.accent(design.ink.accent) : textColor }

    private func scenic(_ s: CGFloat) -> some View {
        ZStack(alignment: .bottomLeading) {
            Artwork(name: design.style.artwork ?? "coast", photo: photo)
            if design.showText {
                LinearGradient(stops: [.init(color: .clear, location: 0.50),
                                       .init(color: .black.opacity(0.87), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                HStack(alignment: .bottom, spacing: s * 0.04) {
                    VStack(alignment: .leading, spacing: s * 0.018) {
                        if !design.detail.isEmpty {
                            Text(design.detail).tracking(s * 0.008)
                                .font(.system(size: s * 0.062, weight: .bold, design: .monospaced))
                                .foregroundStyle(design.ink.accent)
                        }
                        Text(design.title).font(.system(size: s * 0.135, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    Spacer(minLength: 0)
                    Image(systemName: design.motif.rawValue)
                        .font(.system(size: s * 0.119, weight: .semibold))
                        .foregroundStyle(design.ink.accent).padding(.bottom, s * 0.024)
                }
                .lineLimit(1).padding(s * 0.092)
            }
        }
    }

    private func adaptedScenic(_ s: CGFloat) -> some View {
        VStack(spacing: s * 0.045) {
            Artwork(name: design.style.artwork ?? "coast", photo: photo, appearance: appearance)
                .clipShape(RoundedRectangle(cornerRadius: s * 0.085))
            if design.showText {
                HStack(spacing: s * 0.045) {
                    VStack(alignment: .leading, spacing: s * 0.018) {
                        Text(design.title).font(.system(size: s * 0.11, weight: .bold))
                        if !design.detail.isEmpty {
                            Text(design.detail)
                                .font(.system(size: s * 0.067, weight: .semibold, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.76))
                        }
                    }.lineLimit(1)
                    Spacer(minLength: 0)
                    Image(systemName: design.motif.rawValue)
                        .font(.system(size: s * 0.105, weight: .semibold))
                        .foregroundStyle(glyphColor)
                        .cardAccent(appearance)
                }
            }
        }
        .padding(s * 0.09)
    }

    private func plate(_ s: CGFloat) -> some View {
        VStack(spacing: s * 0.055) {
            Image(systemName: design.motif.rawValue)
                .font(.system(size: s * 0.19, weight: .bold))
                .foregroundStyle(appearance.isMonochrome ? glyphColor : design.ink.color)
                .cardAccent(appearance)
            VStack(spacing: s * 0.022) {
                HStack(spacing: s * 0.04) {
                    Circle().frame(width: s * 0.032)
                    Text(design.detail).tracking(s * 0.007)
                        .font(.system(size: s * 0.068, weight: .black, design: .rounded))
                    Circle().frame(width: s * 0.032)
                }
                .foregroundStyle(appearance.isMonochrome ? glyphColor : (design.ink == .ink ? Color.ember : Color(rgb: 0x972B1E)))
                Text(design.title)
                    .font(.system(size: s * 0.199, weight: .heavy, design: .monospaced))
                    .fontWidth(.condensed)
            }
            .lineLimit(1).foregroundStyle(appearance.isMonochrome ? Color.white : design.ink.foreground)
            .padding(.horizontal, s * 0.044)
            .frame(width: s * 0.855, height: s * 0.413)
            .background(appearance.isMonochrome ? Color.clear : design.ink.color, in: RoundedRectangle(cornerRadius: s * 0.06))
            .overlay(RoundedRectangle(cornerRadius: s * 0.041).strokeBorder(appearance.isMonochrome ? Color.white.opacity(0.50) : design.ink.foreground, lineWidth: s * 0.012).padding(s * 0.022))
        }
    }

    private func dateCard(_ s: CGFloat) -> some View {
        let countdown = design.style == .countdown
        let n = design.day.days(from: date)
        let local = Day(date)
        return VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: s * 0.04) {
                Text(countdown ? design.title : "\(local.month) 月  /  \(weekday)")
                    .font(.system(size: s * 0.1, weight: .bold))
                Spacer(minLength: 0)
                Image(systemName: design.motif.rawValue).foregroundStyle(glyphColor)
                    .cardAccent(appearance)
                    .font(.system(size: s * 0.13, weight: .semibold))
            }
            Spacer(minLength: 0)
            HStack(alignment: .firstTextBaseline, spacing: s * 0.023) {
                Text(countdown ? (n == 0 ? "今天" : String(abs(n))) : String(format:"%02d", local.day))
                    .font(.system(size: s * 0.42, weight: .black, design: .rounded)).monospacedDigit()
                if countdown && n != 0 {
                    Text(n > 0 ? "天后" : "天前").font(.system(size: s * 0.09, weight: .bold)).fixedSize()
                }
            }
            .frame(maxHeight: s * 0.47)
            Spacer(minLength: 0)
            Rectangle().frame(height: 1).opacity(0.35)
            Text(countdown ? design.day.short : design.title)
                .font(.system(size: s * 0.088, weight: .semibold, design: .rounded))
                .padding(.top, s * 0.05)
        }
        .lineLimit(1).foregroundStyle(textColor).padding(s * 0.1)
    }

    private func message(_ s: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: s * 0.04) {
            Image(systemName: design.motif.rawValue)
                .font(.system(size: s * 0.18, weight: .bold))
                .foregroundStyle(appearance.isMonochrome ? glyphColor : (design.ink == .ink ? Color.ember : glyphColor))
                .cardAccent(appearance)
            Spacer(minLength: 0)
            Text(design.title).font(.system(size: s * 0.15, weight: .heavy)).lineLimit(3)
            if !design.detail.isEmpty {
                Text(design.detail).tracking(s * 0.008).lineLimit(1)
                    .font(.system(size: s * 0.066, weight: .semibold, design: .monospaced))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(textColor).padding(s * 0.105)
    }
}
