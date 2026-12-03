import ProjectDescription
import ProjectDescriptionHelpers

let project = Project.app(
  infoPlist: [
    "CFBundleDisplayName": "D-Day",
  ],
  dependencies: [
    .feature(.home),
    .feature(.dDayEditor),
    .feature(.folderManager),
    .feature(.reminder),
    .feature(.onboarding),
    .feature(.calendar),
    .client(interface: .dDayStore),
    .client(impl: .dDayStore),
    .client(interface: .photo),
    .client(impl: .photo),
    .client(interface: .localNotification),
    .client(impl: .localNotification),
    .client(interface: .appPreferences),
    .client(impl: .appPreferences),
    .shared(.core),
  ]
)
