# LineageOS 24 for the Galaxy S21 Exynos (o1s): source of build 20270101

Everything needed to rebuild `lineage-24.0-20270101` (NG, MTG and AMTG) for the SM-G991B.

| | |
|---|---|
| `lineage-24.0-20270101.xml` | The full manifest: all 1261 projects, pinned to what the release was built from |
| `patches/` | Our changes to projects we have no fork of. Each folder has a `BASE` file: project, start commit, resulting git tree |
| `apply-patches.sh` | Applies the patches and checks every result against that git tree |
| `vendor_o1s-fonts/` | Optional fonts (Inter and Manrope, OFL-1.1), copied to `vendor/o1s-fonts` by the script |

Projects we do have a fork of carry the tag `lineage-24.0-20270101`: device, common, kernel, `hardware/samsung`,
`lineage-sdk`, Settings, SetupWizard, Aperture, `vendor/mack-apps` and `vendor/amtg`.

## Get the source

You need the [normal LineageOS build setup](https://wiki.lineageos.org/devices/) and about 300 GB of free disk space.

```bash
repo init -u https://github.com/LineageOS/android.git -b lineage-24.0 --git-lfs -g default,gapps
cp lineage-24.0-20270101.xml .repo/manifests/
repo init -m lineage-24.0-20270101.xml
repo sync -c -j4
/path/to/this/folder/apply-patches.sh "$PWD"
```

The script must end with `All good.`

## Build

```bash
(cd vendor/mack-apps && ./fetch-blobs.sh)
(cd vendor/amtg && ./fetch-blobs.sh)

# choose one
export WITHOUT_GAPPS=true          # NG
export WITHOUT_GOOGLE_APP=true     # MTG
export WITH_AMTG=true              # AMTG

source build/envsetup.sh
breakfast o1s
m target-files-package otatools
```

Then sign with your own keys, as described in the
[LineageOS wiki](https://wiki.lineageos.org/signing_builds). A build signed with other keys can't be installed over
ours without formatting data.

Google's apps are not part of this source. `vendor/gapps` comes from MindTheGapps, and `vendor/amtg` only has the
makefiles and a script with pinned checksums.

## Security fixes that are new in this version

All in the kernel, backported from 5.10.y because 5.4 gets no more updates (last release 5.4.302, December 2025):

| CVE | Name | Commits |
|---|---|---|
| CVE-2026-43499 | GhostLock | `rtmutex: Use waiter::task ...`, `locking/rtmutex: Skip remove_waiter() ...` |
| CVE-2026-43284 | Dirty Frag | `xfrm: esp: avoid in-place decrypt ...`, `xfrm: esp: restore combined single-frag length gate` |
| CVE-2026-46300 | Fragnesia | `net: skbuff: preserve shared-frag marker ...`, `net: skbuff: propagate shared-frag marker ...` |
| CVE-2026-99288 | NoisyTCP | `inet: reject unhashed sockets ...`, `net: restore refcount ordering ...` |

If you maintain another 5.4 kernel: 5.4 adds pages to UDP packets in `ip_append_page()`, so the Dirty Frag fix has to set
the shared-frag marker there, as in the 5.10.y version.

## Fixes from the version before (20261231)

- **4:2:2 videos kept the decoder busy** (`patches/hardware_samsung_slsi-linaro_codec2`): the chip decodes 4:2:2 (HEVC,
  VP9), but codec2 has no colour format for the result and retried forever. It now refuses these videos.
- **Time until full** (kernel, `sec_battery_ttf.c`): the estimate used a fixed current per charger type and the full design
  capacity. It now uses the measured current if charging is slow, and the usable capacity.
- **SIM 2 slot on the SIMs page** (Settings, `universal2100-common`): Settings has a new tile category,
  `com.android.settings.category.ia.sims`, and EsimSlotSwitch uses it.
- **AMTG without Lineage Phone** (`vendor/amtg`): Google Phone replaces it.
- **Updater** (`patches/packages_apps_Updater`): large text no longer breaks the header and its buttons, and a failed
  "Install local update" doesn't leave a partial file behind.

## The Updater

`patches/packages_apps_Updater` has all our changes to LineageOS' Updater, also the ones from earlier builds: signed
update lists, emergency notices, and a check of every download against the signed list. Its `README.md` describes the
file formats and what each key can do.

It only works on builds signed with our release key. On a build you signed yourself it doesn't check for updates and only
installs zips you import by hand. To run your own update channel, see "Building your own" in that README.

## Fixes from build 20261229

- **Chrome 159 / Brave freeze** (`patches/system_zygote`): the native zygote crashed because kernel 5.4 does not know
  capability 40, and Android kept retrying. It now skips capabilities the kernel does not have. The second patch
  (from LineageOS Gerrit) stops a similar crash after days of uptime.
- **Clock shapes** (`patches/packages_apps_ThemePicker`): tapping the clock opened a Snackbar that could not be loaded
  in this theme. It is a Toast now.
- **No internet on some Wi-Fi networks** (`patches/packages_modules_Connectivity`): ignore the invalid IPv6 prefix
  `::/64`, from GrapheneOS.

## Fixes from build 20261222

- **WPA3 hotspot** (`patches/external_wpa_supplicant_8`): this Wi-Fi chip does the WPA3 handshake in its own firmware,
  so hostapd has to pass the password down and take the key from the chip.
- **eSIM download** (`patches/packages_apps_OpenEUICC`): the S21's eSIM chip refuses profile data in blocks smaller
  than 255 bytes, except for the last one.
- **NL-Alert / emergency alerts** (`patches/frameworks_opt_telephony`): Samsung's radio puts a 4-byte header before
  each page of a cell broadcast. Android didn't expect it and dropped the message.
