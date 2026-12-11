import CoreKit
import SwiftUI

struct ConnectionLabel: View {
    let config: ConnectionConfigModel

    var body: some View {
        VStack(alignment: .leading) {
            title
            subtitle.font(.caption)
        }
    }

    private var title: Text {
        if let name = config.name { return Text(name) }
        return config.host.isEmpty ? Text("New Connection") : Text(config.host)
    }

    private var subtitle: Text {
        config.host.isEmpty ? Text("No hostname") : Text(config.url)
    }
}

extension ConnectionConfigModel {
    var localizedDisplayName: String {
        host.isEmpty ? String(localized: "New Connection") : displayName
    }
}
