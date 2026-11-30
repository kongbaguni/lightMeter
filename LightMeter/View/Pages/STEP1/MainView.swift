//
//  MainView.swift
//  LightMeter
//
//  Created by Changyeol Seo on 7/24/25.
//

import SwiftUI
import WidgetKit

struct MainView: View {
    @State private var columnVisibility: NavigationSplitViewVisibility = .automatic
    @State private var preferredColumn: NavigationSplitViewColumn = .sidebar
    
    @State private var path = NavigationPath()
    
    var setting: some View {
        NavigationLink {
            SettingView()
        } label: {
            ButtonImageView(systemName: "gearshape")
        }
    }

    func makeButton(isCurrent:Bool, image:String, text:String, onClick:@escaping()->Void) -> some View  {
        Button {
            onClick()
        } label: {
            VStack {
                Image(systemName: image)
                Text(text)
                    .font(.caption)
            }.foregroundStyle(isCurrent ? .white : .white.opacity(0.3))
        }
        .disabled(isCurrent)
        .padding(10)
        .frame(height: 65)
        .background {
            RoundedRectangle(cornerRadius: 5)
                .fill(
                    isCurrent
                    ? Color.mint.opacity(0.7)
                    : Color.gray.opacity(0.5)
                )
        }
        .safeGlassEffect(useInteractive: true, inShape: RoundedRectangle(cornerRadius: 5))
    }


    var main: some View {
        NormalModeView()
    }

    var body: some View {
        NavigationSplitView(
                    columnVisibility: $columnVisibility,
                    preferredCompactColumn: $preferredColumn
        ) {
            MenuView()
        } detail: {
            NavigationStack (path: $path) {
                main
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didEnterBackgroundNotification)) { output in
            WidgetCenter.shared.reloadTimelines(ofKind: "widget")
        }
    }
}

#Preview {
    MainView()
}
