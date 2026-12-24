#!/bin/bash
# Puts the finished app in Apple's own installer window: terms, disk, two tick boxes, installing. Runs after electron-builder has made the app.
set -euo pipefail
cd "$(dirname "$0")/.."
id=app.vercel.rerun-studio version=$(node -p "require('./package.json').version") work=$(mktemp -d)
mkdir "$work"/{app,pkgs,desktop,open}
cp -R "dist/mac-universal/RERUN STUDIO.app" "$work/app/"

# without this macOS updates a copy it finds somewhere else on the Mac and leaves the chosen disk empty
pkgbuild --analyze --root "$work/app" "$work/app.plist"
plutil -replace 0.BundleIsRelocatable -bool NO "$work/app.plist"
pkgbuild --root "$work/app" --component-plist "$work/app.plist" --identifier $id --version "$version" --install-location /Applications "$work/pkgs/app.pkg"

# the tick boxes are two empty packages with a script. $3 is the chosen disk, and the scripts run as root, so they switch to the person at the screen.
cat > "$work/desktop/postinstall" <<'END'
#!/bin/bash
sudo -H -u "$(stat -f %Su /dev/console)" bash -c 'ln -sfn "$1" ~/Desktop/"RERUN STUDIO"' - "${3%/}/Applications/RERUN STUDIO.app"
exit 0
END
cat > "$work/open/postinstall" <<'END'
#!/bin/bash
user=$(stat -f %Su /dev/console)
launchctl asuser "$(id -u "$user")" sudo -u "$user" open "${3%/}/Applications/RERUN STUDIO.app"
exit 0
END
chmod +x "$work"/{desktop,open}/postinstall
for box in desktop open; do pkgbuild --nopayload --scripts "$work/$box" --identifier $id.$box --version "$version" "$work/pkgs/$box.pkg"; done

productbuild --distribution build/pkg/distribution.xml --resources build/pkg --package-path "$work/pkgs" dist/RERUN-STUDIO.pkg
