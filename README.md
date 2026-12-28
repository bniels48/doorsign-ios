# Door Sign for iOS

A companion app for [netbook-onair-sign](https://github.com/bniels48/netbook-onair-sign), the old-netbook ON AIR and weather sign. It puts the sign's phone pages in a real app on an iPhone or iPad.

## Features

- Four tabs: **Control** (put up a status message), **Themes**, **Settings** and **View**
- **View** is a live copy of the sign's screen. The phone or tablet stays awake while it's open, so it works as a desk display, and a tap switches full screen on and off
- Asks for your sign's address once (`doorsign.lan`, `doorsign.local`, an IP address or a full URL)
- Change the address later in the app's menu or in the iOS Settings app, under Door Sign
- Opens on the tab you used last, and each tab keeps its place, so half-typed settings survive a look at another tab
- Pull down to reload, and a two-finger long press for the menu
- A clear screen when the sign can't be reached, with Try again and Change address
- No accidental zooming when you tap a text field

## Install

### AltStore or SideStore

Door Sign is in [bniels48's IPA Stash](https://github.com/bniels48/ipa-stash), one source for all of my iOS apps. Add it, then install Door Sign from it. Updates show up there too.

```
https://raw.githubusercontent.com/bniels48/ipa-stash/main/apps.json
```

### Anything else

Releases ship as an **unsigned IPA**. Sign and install it with the tool you already use (Sideloadly, AltStore, SideStore, TrollStore and so on).

The app talks plain http to your sign, so it works on your home network. Away from home, connect to your home network's VPN first. The sign has no login of its own: keep it off the open internet.

## Requirements

- iOS or iPadOS 16 or newer
- A door sign running [netbook-onair-sign](https://github.com/bniels48/netbook-onair-sign) from December 28, 2026 or later (older versions have no themes page)

## Building

Needs Xcode 26 with the iOS platform installed.

```sh
xcodebuild -project DoorSign.xcodeproj -scheme DoorSign -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' -derivedDataPath build/device \
  CODE_SIGNING_ALLOWED=NO build
mkdir -p dist/Payload
cp -R build/device/Build/Products/Release-iphoneos/DoorSign.app dist/Payload/
(cd dist && zip -qry DoorSign-unsigned.ipa Payload && rm -rf Payload)
```

## License

MIT. See [LICENSE](LICENSE).
