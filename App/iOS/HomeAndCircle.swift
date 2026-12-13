import SwiftUI

/// Which phone screen is up. Most demos stay on one; the film moves between them.
enum RootScreen: Equatable { case walker, watcher, stage, home, circle, you, protect, login, streetlight }

@MainActor
@Observable
final class Router {
    var screen: RootScreen = .walker
}

private let link = Color(0x4558BF)

struct HomeGround: View {
    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(stops: [.init(color: Color(0xE6DEFC), location: 0), .init(color: Color(0xE2E3FD), location: 0.45),
                                   .init(color: Color(0xDFE7FF), location: 1)], startPoint: .top, endPoint: .bottom)
            Ellipse()
                .fill(RadialGradient(colors: [Color(0xF1D9F6, 0.75), Color(0xF1D9F6, 0)], center: .center, startRadius: 0, endRadius: 210))
                .frame(width: 420, height: 300)
                .offset(x: 120, y: -150)
        }
        .frame(width: 402, height: 874, alignment: .topLeading)
        .ignoresSafeArea()
    }
}

struct HeartBadge: View {
    var body: some View {
        Circle().fill(Ink.love).frame(width: 18, height: 18)
            .overlay(Icon(name: .heart, size: 12, color: .white, filled: true, lineWidth: 1.3))
            .overlay(Circle().strokeBorder(Ink.sheetSolid, lineWidth: 2).padding(-2))
    }
}

// MARK: - 11 Your circle: see YourCircle.swift
