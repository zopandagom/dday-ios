import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(.widget, clients: [.dDayStore, .appPreferences], shared: [.core, .designSystem])
