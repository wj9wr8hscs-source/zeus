[app]
title = Marauder Wardrive
package.name = marauderwardrive
package.domain = org.wardrive
source.dir = .
source.include_exts = py,kv,png,jpg,atlas,json,md
version = 0.1.0
requirements = python3,kivy,plyer
orientation = portrait
fullscreen = 0
android.minapi = 26
android.api = 35
android.archs = arm64-v8a, armeabi-v7a
android.permissions = READ_MEDIA_IMAGES,READ_MEDIA_VIDEO,READ_MEDIA_AUDIO
android.private_storage = True
android.accept_sdk_license = True
android.skip_update = True

[buildozer]
log_level = 2
warn_on_root = 1
