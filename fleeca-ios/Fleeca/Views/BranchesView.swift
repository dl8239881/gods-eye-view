import CoreLocation
import MapKit
import SwiftUI

struct BranchesView: View {
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 25.782, longitude: -80.165),
        span: MKCoordinateSpan(latitudeDelta: 0.12, longitudeDelta: 0.12)
    )
    @State private var selected: Branch?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Branches")
                .font(.system(size: 32, weight: .heavy))
                .foregroundColor(FleecaTheme.ink)
                .padding(.horizontal, 20)
                .padding(.top, 16)
            Text("Two branches in Vice City. Both open this morning.")
                .font(.system(size: 14))
                .foregroundColor(FleecaTheme.ink.opacity(0.5))
                .padding(.horizontal, 20)
                .padding(.bottom, 10)

            Map(coordinateRegion: $region, annotationItems: Branch.all) { branch in
                MapAnnotation(coordinate: branch.coordinate) {
                    Button {
                        selected = branch
                        region.center = branch.coordinate
                    } label: {
                        VStack(spacing: 2) {
                            FleecaMark(size: 28)
                            Text(branch.name)
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundColor(FleecaTheme.ink)
                                .padding(.horizontal, 4)
                                .background(Color.white.opacity(0.9))
                                .clipShape(Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(height: 240)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .padding(.horizontal, 20)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    section("Vice City", branches: Branch.all.filter { $0.region == .viceCity })
                    section("Still at home in Los Santos and Blaine County", branches: Branch.all.filter { $0.region == .losSantos })
                }
                .padding(20)
            }
        }
        .background(FleecaTheme.paper)
    }

    private func section(_ title: String, branches: [Branch]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .foregroundColor(FleecaTheme.fleeca)
            ForEach(branches) { branch in
                Button {
                    selected = branch
                    region.center = branch.coordinate
                } label: {
                    branchCard(branch)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func branchCard(_ branch: Branch) -> some View {
        let open = branch.hours.isOpen()
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(branch.name)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(FleecaTheme.ink)
                Spacer()
                Text(open ? "Open now" : "Closed")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(open ? FleecaTheme.fleeca : FleecaTheme.ink.opacity(0.4))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(open ? FleecaTheme.mintSoft : FleecaTheme.ink.opacity(0.06))
                    .clipShape(Capsule())
            }
            Text("\(branch.address), \(branch.city)")
                .font(.system(size: 13))
                .foregroundColor(FleecaTheme.ink.opacity(0.55))
            Text(branch.hours.summary)
                .font(.system(size: 13))
                .foregroundColor(FleecaTheme.ink.opacity(0.7))
            if let note = branch.note {
                Text(note)
                    .font(.system(size: 12))
                    .foregroundColor(FleecaTheme.bronze)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(selected?.id == branch.id ? FleecaTheme.mintSoft : Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}
