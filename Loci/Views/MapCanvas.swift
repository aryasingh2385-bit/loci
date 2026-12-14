import MapKit
import SwiftUI

struct MapCanvas: View {
    /// Shared with MapControls so the 3D button can sit down by the other map buttons.
    var mapScope: Namespace.ID
    @EnvironmentObject private var model: AppModel
    @EnvironmentObject private var simulation: SimulationEngine
    @EnvironmentObject private var favorites: FavoritesStore
    @EnvironmentObject private var device: DeviceLocationMonitor

    var body: some View {
        MapReader { proxy in
            Map(position: $model.position, scope: mapScope) {
                if device.isAuthorized {
                    UserAnnotation(anchor: .center) { _ in
                        MyLocationDot()
                    }
                }

                ForEach(favorites.items) { favorite in
                    Annotation(favorite.name, coordinate: favorite.coordinate.clCoordinate, anchor: .center) {
                        FavoriteMarker()
                            .onTapGesture {
                                model.select(favorite.coordinate, title: favorite.name, address: favorite.address ?? "", meters: 1200)
                            }
                    }
                    .annotationTitles(.hidden)
                }

                if let draft = model.routeDraft, simulation.mode != .route, draft.points.count > 1 {
                    MapPolyline(coordinates: draft.coordinates.map(\.clCoordinate))
                        .stroke(Theme.accent.opacity(0.7), style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [2, 8]))
                }

                if simulation.routeCoordinates.count > 1 {
                    MapPolyline(coordinates: simulation.routeCoordinates)
                        .stroke(Theme.accentGradient, style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round))
                }

                if let selection = model.selection {
                    Annotation(model.displayTitle, coordinate: selection.clCoordinate, anchor: .bottom) {
                        DroppedPin()
                            .id(model.selectionID)
                    }
                    .annotationTitles(.hidden)
                }

                if let location = simulation.location {
                    Annotation("Simulated", coordinate: location.coordinate, anchor: .center) {
                        SimulatedLocationDot(course: location.course, isPaused: simulation.isPaused || simulation.isFinished)
                    }
                    .annotationTitles(.hidden)
                }
            }
            .mapStyle(model.mapStyle.style)
            .mapControls {
                MapCompass()
                MapScaleView()
            }
            .onTapGesture(coordinateSpace: .local) { point in
                guard let coordinate = proxy.convert(point, from: .local) else { return }
                model.select(coordinate.geo, flyTo: false)
            }
            .onMapCameraChange(frequency: .onEnd) { context in
                model.visibleRegion = context.region
            }
            .sensoryFeedback(.impact(weight: .light), trigger: model.selectionID)
        }
    }
}
