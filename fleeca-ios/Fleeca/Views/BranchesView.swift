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
                .font(.system(size: 32, weight: .heavy, design: .rounded))
                .foregroundColor(FleecaTheme.ink)
                .padding(.horizontal, 20)
                .padding(.top, 16)
            Text("Two branches in Vice City. Both open this morning.")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(FleecaTheme.muted)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            Map(coordinateRegion: $region, annotationItems: Branch.all) { branch in
                MapAnnotation(coordinate: branch.coordinate) {
                    Button {
                        FleecaHaptics.tap()
                        selected = branch
                        region.center = branch.coordinate
                    } label: {
                        VStack(spacing: 2) {
                            FleecaMark(size: 30)
                                .shadow(color: Color.black.opacity(0.18), radius: 6, y: 3)
                            Text(branch.name)
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundColor(FleecaTheme.ink)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 3)
                                .background(FleecaTheme.surface.opacity(0.94))
                                .clipShape(Capsule())
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
            .frame(height: 228)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(FleecaTheme.hairline, lineWidth: 1)
            )
            .padding(.horizontal, 20)
            .shadow(color: Color.black.opacity(0.06), radius: 14, y: 6)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    section("Vice City", branches: Branch.all.filter { $0.region == .viceCity })
                    section("Still at home in Los Santos and Blaine County", branches: Branch.all.filter { $0.region == .losSantos })
                }
                .padding(20)
            }
        }
        .background(FleecaTheme.paper.ignoresSafeArea())
    }

    private func section(_ title: String, branches: [Branch]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .semibold, design: .rounded))
                .foregroundColor(FleecaTheme.fleeca)
            ForEach(branches) { branch in
                Button {
                    FleecaHaptics.tap()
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
        return HStack(alignment: .top, spacing: 12) {
            FleecaMark(size: 36)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(branch.name)
                        .font(.system(size: 17, weight: .semibold, design: .rounded))
                        .foregroundColor(FleecaTheme.ink)
                    Spacer()
                    Text(open ? "Open now" : "Closed")
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundColor(open ? FleecaTheme.fleeca : FleecaTheme.muted)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(open ? FleecaTheme.mintSoft : FleecaTheme.ink.opacity(0.06))
                        .clipShape(Capsule())
                }
                Text("\(branch.address), \(branch.city)")
                    .font(.system(size: 13))
                    .foregroundColor(FleecaTheme.muted)
                Text(branch.hours.summary)
                    .font(.system(size: 13))
                    .foregroundColor(FleecaTheme.ink.opacity(0.7))
                if let note = branch.note {
                    Text(note)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(FleecaTheme.bronze)
                }
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(selected?.id == branch.id ? FleecaTheme.mintSoft : FleecaTheme.surface)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.04), radius: 10, y: 4)
    }
}
