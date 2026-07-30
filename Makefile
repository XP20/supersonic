build:
	go build -tags migrated_fynedo

# dylibbundler doesn't seem to pick up on the Python framework dependency,
# so the last 3 cmds move it over manually. This is a bit fragile though
# since it assumes a specific location and version of the dependency
package_macos:
	fyne package -os darwin -tags migrated_fynedo

bundledeps_macos_homebrew:
	dylibbundler -od -b -x ./Supersonic.app/Contents/MacOS/supersonic -d ./Supersonic.app/Contents/Frameworks/ -p @executable_path/../Frameworks/
	./scripts/copy_python_dep_osx.sh
	codesign --force --deep --preserve-metadata=entitlements,requirements,flags,runtime --sign - "./Supersonic.app/Contents/MacOS/supersonic"

bundledeps_macos_macports:
	dylibbundler -od -b -x ./Supersonic.app/Contents/MacOS/supersonic -d ./Supersonic.app/Contents/Frameworks/ -p @executable_path/../Frameworks/
	codesign --force --deep --preserve-metadata=entitlements,requirements,flags,runtime --sign - "./Supersonic.app/Contents/MacOS/supersonic"

bundledeps_macos_highsierra:
	mkdir ./Supersonic.app/Contents/Frameworks
	cp -R res/libs/mac_x64/mpv/* ./Supersonic.app/Contents/Frameworks
	install_name_tool -change "/usr/local/opt/mpv/lib/libmpv.2.dylib" "@executable_path/../Frameworks/libmpv.2.dylib" "./Supersonic.app/Contents/MacOS/supersonic"

zip_macos:
	zip --symlinks -r Supersonic.zip Supersonic.app/

package_windows:
	fyne package -os windows -tags migrated_fynedo

package_linux:
	fyne package -os linux -tags migrated_fynedo

package_android:
	fyne package -os android -appID com.supersonic.app -name Supersonic

bundledeps_android:
ifndef ANDROID_BUILD_TOOLS
	$(error ANDROID_BUILD_TOOLS is not set. Example: export ANDROID_BUILD_TOOLS=$$ANDROID_SDK_ROOT/build-tools/36.0.0)
endif
	# in-place bundle libs for all ABIs into apk
	(cd res/libs/android && zip -u $(CURDIR)/Supersonic.apk lib/*/*.so)

	# remove stale signature files
	zip -d Supersonic.apk "META-INF/*"
	$(ANDROID_BUILD_TOOLS)/zipalign -f -p 4 Supersonic.apk Supersonic-align.apk
	mv ./Supersonic-align.apk Supersonic.apk

	# WARN: A proper keystore should be generated and reused across releases
	# ensure a debug keystore exists for signing
	test -f ~/.android/debug.keystore || keytool -genkey -v \
		-keystore ~/.android/debug.keystore -alias androiddebugkey \
		-storepass android -keypass android -keyalg RSA -keysize 2048 \
		-validity 10950 -dname "CN=Supersonic Debug"

	# re-sign release for bundled libs
	$(ANDROID_BUILD_TOOLS)/apksigner sign \
		--ks ~/.android/debug.keystore \
		--ks-pass pass:android \
		--ks-key-alias androiddebugkey Supersonic.apk

.PHONY: lint
lint:
	golangci-lint run
