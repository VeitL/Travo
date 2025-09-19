# Travo - Info.plist Configuration

## Required Privacy Permissions

Add these keys to your Info.plist file in Xcode:

### Photo Library Access (for trip cover images)
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Travo needs access to your photos to add cover images to your trips</string>
```

### Calendar Access (future feature)
```xml
<key>NSCalendarsUsageDescription</key>
<string>Travo can sync your travel activities with your calendar</string>
```

### Location Services (for map features)
```xml
<key>NSLocationWhenInUseUsageDescription</key>
<string>Travo uses your location to show nearby activities and provide directions</string>
```

### Contacts Access (for trip sharing)
```xml
<key>NSContactsUsageDescription</key>
<string>Travo needs access to contacts to share trips with your travel companions</string>
```

## App Transport Security (for API calls)

If connecting to external APIs that don't use HTTPS:
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <false/>
    <key>NSExceptionDomains</key>
    <dict>
        <!-- Add specific domains here if needed -->
    </dict>
</dict>
```

## URL Schemes (for email forwarding)

```xml
<key>CFBundleURLTypes</key>
<array>
    <dict>
        <key>CFBundleURLSchemes</key>
        <array>
            <string>travo</string>
        </array>
        <key>CFBundleURLName</key>
        <string>com.yourcompany.travo</string>
    </dict>
</array>
```

## Document Types (for importing trip files)

```xml
<key>CFBundleDocumentTypes</key>
<array>
    <dict>
        <key>CFBundleTypeName</key>
        <string>Travo Trip</string>
        <key>CFBundleTypeRole</key>
        <string>Editor</string>
        <key>LSHandlerRank</key>
        <string>Owner</string>
        <key>LSItemContentTypes</key>
        <array>
            <string>com.yourcompany.travo.trip</string>
        </array>
    </dict>
</array>
```

## Exported Type Identifiers

```xml
<key>UTExportedTypeDeclarations</key>
<array>
    <dict>
        <key>UTTypeConformsTo</key>
        <array>
            <string>public.data</string>
        </array>
        <key>UTTypeDescription</key>
        <string>Travo Trip Document</string>
        <key>UTTypeIdentifier</key>
        <string>com.yourcompany.travo.trip</string>
        <key>UTTypeTagSpecification</key>
        <dict>
            <key>public.filename-extension</key>
            <array>
                <string>travo</string>
            </array>
        </dict>
    </dict>
</array>
```

## Background Modes (for future features)

```xml
<key>UIBackgroundModes</key>
<array>
    <string>fetch</string>
    <string>remote-notification</string>
</array>
```

## Supported Interface Orientations

```xml
<key>UISupportedInterfaceOrientations</key>
<array>
    <string>UIInterfaceOrientationPortrait</string>
    <string>UIInterfaceOrientationLandscapeLeft</string>
    <string>UIInterfaceOrientationLandscapeRight</string>
</array>
<key>UISupportedInterfaceOrientations~ipad</key>
<array>
    <string>UIInterfaceOrientationPortrait</string>
    <string>UIInterfaceOrientationPortraitUpsideDown</string>
    <string>UIInterfaceOrientationLandscapeLeft</string>
    <string>UIInterfaceOrientationLandscapeRight</string>
</array>
```

## Note
Remember to add these configurations through Xcode's Info.plist editor to ensure proper formatting and to avoid syntax errors.
