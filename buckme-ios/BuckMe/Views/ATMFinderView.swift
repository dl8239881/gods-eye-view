import MapKit
import SwiftUI

struct ATMFinderView: View {
    @EnvironmentObject private var store: BuckStore
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 25.782, longitude: -80.175),
        span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
    )

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "ATM Finder", subtitle: "Find the nearest cash machine")
                .padding(.horizontal, 18)
                .padding(.top, 8)

            map
                .frame(height: 280)
                .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
                .padding(18)

            ScrollView {
                VStack(spacing: 10) {
                    ForEach(BuckSeed.atms) { pin in
                        atmRow(pin)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 24)
            }
        }
        .background(NeonBackground())
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarHidden(false)
    }

    @ViewBuilder
    private var map: some View {
        if #available(iOS 17.0, *) {
            Map(initialPosition: .region(region)) {
                ForEach(BuckSeed.atms) { pin in
                    Marker(pin.neighborhood, coordinate: CLLocationCoordinate2D(latitude: pin.latitude, longitude: pin.longitude))
                        .tint(store.selectedATMID == pin.id ? BuckTheme.teal : BuckTheme.magenta)
                }
            }
            .mapStyle(.standard(elevation: .realistic))
        } else {
            Map(coordinateRegion: $region, annotationItems: BuckSeed.atms) { pin in
                MapMarker(
                    coordinate: CLLocationCoordinate2D(latitude: pin.latitude, longitude: pin.longitude),
                    tint: store.selectedATMID == pin.id ? BuckTheme.teal : BuckTheme.magenta
                )
            }
        }
    }

    private func atmRow(_ pin: ATMPin) -> some View {
        let selected = store.selectedATMID == pin.id
        return BuckCardSurface(highlighted: selected) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(pin.name.uppercased())
                        .font(BuckTheme.display(16))
                        .foregroundStyle(BuckTheme.cream)
                    Text(pin.neighborhood)
                        .font(BuckTheme.body(13))
                        .foregroundStyle(BuckTheme.mute)
                }
                Spacer()
                Button(selected ? "Remove Destination" : "Set Destination") {
                    store.setSelectedATM(selected ? nil : pin.id)
                    region.center = CLLocationCoordinate2D(latitude: pin.latitude, longitude: pin.longitude)
                    region.span = MKCoordinateSpan(latitudeDelta: 0.04, longitudeDelta: 0.04)
                }
                .font(BuckTheme.display(13))
                .foregroundStyle(selected ? BuckTheme.gold : BuckTheme.teal)
                .accessibilityIdentifier("atm-\(pin.id)")
            }
        }
    }
}
