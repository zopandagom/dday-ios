import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.feature(.calendar, clients: [.dDayStore, .appPreferences], shared: [.core, .designSystem])
