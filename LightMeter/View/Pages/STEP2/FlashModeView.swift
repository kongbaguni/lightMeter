//
//  FlashControllerView.swift
//  LightMeter
//
//  Created by 서창열 on 11/18/25.
//

import Foundation
import SwiftUI

struct FlashModeView : View {
    @State var currentLens:Models.Lens = Models.Lens.currentLens!

    @State var isoItem: Models.Item = .empty
    @State var apertureItem:Models.Item = .empty
    @State var flashItem: Models.Item = .empty
    @State var distanceItem: Models.Item = .empty
    
    
    @AppStorage("iso") var iso:Double = 0.0
    @AppStorage("aperture") var aperture:Double = 0.0

    @AppStorage("distance") var distance:Double = 0.0
    
    @AppStorage("flash") var flash:Double = 0.0
    
    @AppStorage("flashGN") var flashGN:Double = 15
    @AppStorage("flashLevel") var flashLevel:Int = 7
    @AppStorage("flashStepInterpolation") var flashStepInterpolation:Int = 0
    @AppStorage("usediffuser") var usediffuser:Bool = false
    @AppStorage("filterType") var filterTypeRawValue: Int = 0
    
    @State var flashModel:Flash? = nil
    var fixedISO:Int {
        Int(makefilteredISO(iso: iso))
    }

    /** 계산된 적정 플래시 밝기 */
    var rightGN:Double {
        // ISO with filter applied
        let iso = makefilteredISO(iso: isoItem.value)
        // Convert distance from cm to m
        let d = distanceItem.value * 0.01
        // A one-stop loss requires a sqrt(2) increase in guide number.
        let diffuserStops: Double = usediffuser ? 1.0 : 0.0
        let diffuserFactor = pow(2.0, diffuserStops / 2.0)

        // Standard GN requirement:
        // requiredGN = fNumber × distance(m) × sqrt(ISO / 100) × 2^(diffuserStops / 2)
        return apertureItem.value
            * d
            * sqrt(iso / 100.0)
            * diffuserFactor
    }
    
    func makeFlash() {
        flashModel = .init(GN: flashGN, stop: flashLevel, stepInterpolation: .init(rawValue: flashStepInterpolation) ?? .none)
    }
    
    func selectNearestFlashLevel() {
        guard let match = flashModel?.nearestItem(to: rightGN) else { return }
        flashItem = match
        flash = match.value
    }
    
    var toggleUsediffuserView : some View  {
        HStack {
            Text("use diffuser")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)

            ImageButtonView(systemName: usediffuser ? "lightswitch.on" : "lightswitch.off" , onClick: {
                usediffuser.toggle()
            })
        }
    }
    
    
    var lensListNavigationItem : some View {
        NavigationLink {
            LensListView()
        } label : {
            HStack {
                Text(currentLens.brand)
                    .bold()
                    .foregroundStyle(.primary)
                Text(currentLens.name)
                    .foregroundStyle(.secondary)
            }
        }
    }
    
    func makefilteredISO(iso:Double)->Double {
        let type = FilterType(rawValue: filterTypeRawValue) ?? .clear
        let factor = pow(2.0, -type.stop)
        return iso * factor
    }
    
    
    var indicaterView: some View {
        LightMetterIndicatorView(ev: rightGN, settingEv: flash, padding: 20)
    }
    
    var flashCtrlView : some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Flash")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Text(String(format: "GN%0.2f", rightGN))
                NavigationLink {
                    FlashSettingView()
                } label: {
                    Text(String(format:"GN%0.2f", Double(flashItem.value)))
                        .foregroundStyle(.primary)
                }
                
            }
            DialView(items: flashModel?.items ?? [], currentItem: $flashItem)
        }
    }
    
    var distanceCtlView : some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Distance")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Text(String(format:"%0.2fcm", Double(distanceItem.value)))
                    .foregroundStyle(.primary)
            }
            DialView(items: Distance.defaultDistance.items, currentItem: $distanceItem)
        }
    }
    var isoCtlView : some View {
        VStack(alignment: .leading) {
            HStack {
                Text("ISO")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                Text("\(Int(isoItem.value))")
                    .foregroundStyle(.primary)
                Text("\(fixedISO)")
                    .foregroundStyle(.red)
            }
            DialView(items: Models.ISO.items.reversed(), currentItem: $isoItem)
        }
    }
    
    var apertureCtlView : some View {
        VStack(alignment: .leading) {
            HStack {
                Text("Aperture").font(.system(size: 12)).foregroundStyle(.secondary)
                Text("f").foregroundStyle(.secondary)
                Text(apertureItem.title).foregroundStyle(.primary)
                
                Text("lens").foregroundStyle(.secondary)
                lensListNavigationItem
            }
            DialView(items: currentLens.items.reversed(), currentItem: $apertureItem)
        }
    }
    var controllerView : some View {
        VStack {
            VStack(alignment: .leading) {
                flashCtrlView
                HStack {
                    isoCtlView
                    distanceCtlView
                }
                apertureCtlView
            }
                        
            HStack {
                Text("filter")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                FilterTypeView()
                toggleUsediffuserView
            }.padding(.vertical, 8)
            
        }
    }
    
    var adView : some View {
#if !targetEnvironment(simulator)
        NativeAdView()
            .padding(.bottom, .safeAreaInsetBottom)
        
#else
        EmptyView()
#endif
    }
    
    func initData() {
        if isoItem == .empty {
            isoItem = Models.ISO.items.first!
            for item in Models.ISO.items {
                if item.value == iso {
                    isoItem = item
                }
            }
        }
        
        if apertureItem == .empty {
            
            for item in currentLens.items {
                Log.debug(aperture)
                if item.value == aperture {
                    apertureItem = item
                }
            }
            if apertureItem == .empty {
                apertureItem = currentLens.items.first!
            }
        } else if currentLens.items.isEmpty == false && currentLens.items.contains(apertureItem) == false {
            apertureItem = currentLens.items.first!
        }
        
        if distanceItem == .empty {
            let items = Distance.defaultDistance.items
            distanceItem = items.first!
            for item in items {
                if item.value == distance {
                    distanceItem = item
                    break
                }
            }
        }
        makeFlash()
        if let flashModel = flashModel {
            if flashModel.items.isEmpty == false && flashModel.items.contains(flashItem) == false {
                flashItem = flashModel.items.first!
            }
            if flashItem == .empty {
                for item in flashModel.items {
                    if item.value == flash {
                        flashItem = item
                        break
                    }
                }
            }
        }
        selectNearestFlashLevel()
    }
    
    func loadData() {
        if let lens = Models.Lens.currentLens {
            currentLens = lens
        }
        initData()
    }
    
    var body: some View {
        GeometryReader { geo in
            if geo.size.width > geo.size.height {
                HStack {
                    VStack {
                        indicaterView
                        adView
                    }
                    VStack {
                        controllerView
                            .padding(10)
                    }
                }
                
            }
            else {
                VStack {
                    indicaterView
                    controllerView
                        .padding(10)
                    adView
                }
            }
        }
        .onAppear {
            initData()

         
        }
        .onChange(of: isoItem) { oldValue, newValue in
            iso = newValue.value
            selectNearestFlashLevel()
        }
        .onChange(of: apertureItem) { oldValue, newValue in
            aperture = newValue.value
            selectNearestFlashLevel()
        }
        .onChange(of: distanceItem) { oldValue, newValue in
            distance = newValue.value
            selectNearestFlashLevel()
        }
        .onChange(of: flashItem) { oldValue, newValue in
            flash = newValue.value
        }
        .onChange(of: usediffuser) { newValue in
            selectNearestFlashLevel()
        }
        .onChange(of: filterTypeRawValue) { newValue in
            selectNearestFlashLevel()
        }
        .onReceive(NotificationCenter.default.publisher(for: .lightMetterSettingChanged)) { output in
            loadData()
        }
        
        
    }
}

#Preview {
    NavigationStack {
        FlashModeView()
    }
}

